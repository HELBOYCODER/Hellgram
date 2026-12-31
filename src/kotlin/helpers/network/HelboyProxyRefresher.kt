package desu.inugram.helpers.network

import android.content.Context
import android.content.SharedPreferences
import desu.inugram.InuConfig
import org.telegram.messenger.AndroidUtilities
import org.telegram.messenger.FileLog
import org.telegram.messenger.MessagesController
import org.telegram.messenger.NotificationCenter
import org.telegram.messenger.SharedConfig
import org.telegram.tgnet.ConnectionsManager
import org.telegram.utils.proxy.ProxySettings
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.atomic.AtomicBoolean

// helboy: fresh MTProto proxy pool fetched from the top community list
// (SoliSpirit/mtproto on GitHub — most starred, auto-updated daily).
//
// Behaviour:
// - every 20 minutes, if the Hellboy Tunnel is NOT connected/healthy, fetch a fresh
//   proxy list and merge it into the Telegram proxy list (the user sees them in the proxy
//   screen and picks one themselves).
// - P1-02: a tunnel failure no longer silently connects the user to a random public proxy.
//   Auto-connect is opt-in only (`InuConfig.HELBOY_AUTO_CONNECT_FRESH_PROXY`, default off).
// - ProxyListActivity exposes a manual "refresh proxies" button that forces a fetch.
object HelboyProxyRefresher {

    const val SOURCE_URL = "https://raw.githubusercontent.com/SoliSpirit/mtproto/master/all_proxies.txt"
    private const val PREFS = "helboy_proxy_refresh"
    private const val KEY_LAST_FETCH = "last_fetch_ms"
    private const val KEY_SEEN = "seen_proxies"
    private const val INTERVAL_MS = 20 * 60 * 1000L

    @Volatile private var fetching = AtomicBoolean(false)
    @Volatile var lastFetchResult: String = ""
        private set
    @Volatile var lastFetchTime: Long = 0
        private set

    private fun prefs(ctx: Context): SharedPreferences =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    @JvmStatic
    fun isDue(ctx: Context): Boolean {
        // wall clock, not elapsedRealtime: the value is persisted across reboots, and uptime resets
        // to 0 on each boot which used to make "now - lastFetch" negative for hours.
        val last = prefs(ctx).getLong(KEY_LAST_FETCH, 0L)
        if (last <= 0L) return true
        val now = System.currentTimeMillis()
        if (now < last) return true // clock moved backwards -> treat as due
        return now - last > INTERVAL_MS
    }

    /** Called from BuiltInTunnelHelper when the tunnel failed/lost connection. */
    @JvmStatic
    fun onTunnelDown(ctx: Context) {
        if (!isDue(ctx)) return
        // P1-02: only merge the fresh list. Never auto-connect unless the user explicitly opted in.
        refreshAsync(ctx, autoConnect = InuConfig.HELBOY_AUTO_CONNECT_FRESH_PROXY.value)
    }

    /** Manual refresh (proxy screen button) — always fetches, never auto-connects. */
    @JvmStatic
    fun refreshAsync(ctx: Context, autoConnect: Boolean) {
        if (!fetching.compareAndSet(false, true)) return
        Thread {
            try {
                val proxies = fetchList()
                lastFetchTime = System.currentTimeMillis()
                if (proxies.isEmpty()) {
                    lastFetchResult = "no proxies in source"
                    return@Thread
                }
                val p = prefs(ctx)
                // copy: SharedPreferences.getStringSet must never be mutated in place
                val seen = HashSet(p.getStringSet(KEY_SEEN, emptySet()) ?: emptySet())
                // entiny: cap growth — the source pushes ~180 rows and this ran every 20 min,
                // so unbounded adds bloated SharedConfig and made every list re-render janky.
                val limit = 60
                val fresh = ArrayList<SharedConfig.ProxyInfo>(limit)
                for (line in proxies) {
                    if (fresh.size >= limit) break
                    val info = try {
                        parseProxy(line)
                    } catch (_: Throwable) {
                        null
                    } ?: continue
                    val k = keyOf(info)
                    if (seen.contains(k) || fresh.any { keyOf(it) == k }) continue
                    seen.add(k)
                    fresh.add(info)
                }
                val firstNew = fresh.firstOrNull()
                // SharedConfig + prefs belong on the main thread (P1-02 data race fix)
                AndroidUtilities.runOnUIThread {
                    try {
                        for (info in fresh) SharedConfig.addProxy(info)
                        p.edit().putStringSet(KEY_SEEN, seen)
                            .putLong(KEY_LAST_FETCH, System.currentTimeMillis()).apply()
                        lastFetchResult = "+${fresh.size} fresh proxies (${proxies.size} in source)"
                        if (autoConnect && firstNew != null) {
                            // only reached when HELBOY_AUTO_CONNECT_FRESH_PROXY is explicitly enabled
                            SharedConfig.currentProxy = firstNew
                            val s = firstNew.settings
                            MessagesController.getGlobalMainSettings().edit()
                                .putBoolean("proxy_enabled", true).apply()
                            ConnectionsManager.setProxySettings(true, s)
                        }
                        if (fresh.isNotEmpty()) {
                            NotificationCenter.getGlobalInstance()
                                .postNotificationName(NotificationCenter.proxySettingsChanged)
                        }
                    } catch (t: Throwable) {
                        FileLog.e(t)
                    }
                }
            } catch (t: Throwable) {
                lastFetchResult = "fetch failed: ${t.message}"
                FileLog.e(t)
            } finally {
                fetching.set(false)
            }
        }.start()
    }

    private fun fetchList(): List<String> {
        return try {
            val conn = URL(SOURCE_URL).openConnection() as HttpURLConnection
            conn.connectTimeout = 10000
            conn.readTimeout = 15000
            conn.setRequestProperty("User-Agent", "Helboy/1.0")
            try {
                conn.inputStream.bufferedReader().use { reader ->
                    reader.readLines().filter { it.contains("/proxy?") }
                }
            } finally {
                conn.disconnect()
            }
        } catch (t: Throwable) {
            FileLog.e(t)
            emptyList()
        }
    }

    // supports https://t.me/proxy?... and tg://proxy?... links
    @JvmStatic
    fun parseProxy(line: String): SharedConfig.ProxyInfo? {
        val cleaned = line.trim()
        val q = cleaned.indexOf('?')
        if (q < 0) return null
        val params = cleaned.substring(q + 1).split('&')
            .mapNotNull {
                val i = it.indexOf('=')
                if (i <= 0) null else it.substring(0, i) to it.substring(i + 1)
            }.toMap()
        val server = params["server"]?.trimEnd('.') ?: return null
        val port = params["port"]?.toIntOrNull() ?: return null
        val secret = params["secret"] ?: return null
        if (server.isBlank() || port !in 1..65535) return null
        // MTProto secrets are hex: 32 chars (plain), 34 (dd + 32), or ee + 32 + hex domain
        if (secret.length < 32 || secret.length > 512 || !secret.all { it in "0123456789abcdefABCDEF" }) return null
        return SharedConfig.ProxyInfo(
            ProxySettings.builder()
                .setType(ProxySettings.Type.MTPROTO)
                .setAddress(server)
                .setPort(port)
                .setSecret(secret)
                .build()
        )
    }

    private fun keyOf(info: SharedConfig.ProxyInfo): String =
        "${info.settings.address}:${info.settings.port}:${info.settings.secret}"
}
