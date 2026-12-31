package desu.inugram.helpers.helboy

import android.util.Log
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import desu.inugram.helpers.network.BuiltInTunnelHelper
import desu.inugram.helpers.network.TunnelHttpBridge

// helboy: routes all WebView traffic through the built-in tunnel's local HTTP port
object HelboyWebViewProxy {
    private const val TAG = "InuHelboyProxy"
    @Volatile private var activeRule: String? = null
    @Volatile private var desiredRule: String? = null
    @Volatile private var generation = 0L

    @JvmStatic
    fun applyFromTunnel() {
        if (!BuiltInTunnelHelper.isActive()) {
            clear()
            return
        }
        // entiny: prefer the HTTP->SOCKS bridge. Chromium only speaks HTTP proxies, and the
        // engine's own HTTP listener is not always up, so pointing here at HTTP_PORT left WebView
        // streams failing on exactly the networks the tunnel is for.
        val bridge = TunnelHttpBridge.ensureStarted(BuiltInTunnelHelper.SOCKS_PORT)
        setProxy("127.0.0.1", if (bridge > 0) bridge else BuiltInTunnelHelper.HTTP_PORT)
    }

    private fun setProxy(host: String, port: Int) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) {
            Log.w(TAG, "PROXY_OVERRIDE unsupported; WebView stays direct")
            return
        }
        val rule = "$host:$port"
        if (desiredRule == rule && activeRule == rule) return
        desiredRule = rule
        val gen = ++generation
        try {
            // P1-19: no addDirect() fallback — if the local proxy is down the WebView request must
            // fail instead of silently leaking direct traffic around the tunnel.
            val config = ProxyConfig.Builder()
                .addProxyRule(rule)
                .build()
            ProxyController.getInstance().setProxyOverride(config, { it.run() }) {
                if (gen == generation) activeRule = rule
            }
        } catch (e: Throwable) {
            Log.e(TAG, "failed to set WebView proxy", e)
        }
    }

    @JvmStatic
    fun clear() {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) return
        // P1-19: always queue a clear (even if activeRule is still null because the async set
        // callback has not arrived yet); the generation check drops the stale set callback.
        desiredRule = null
        val gen = ++generation
        try {
            ProxyController.getInstance().clearProxyOverride({ it.run() }) {
                if (gen == generation) activeRule = null
            }
        } catch (t: Throwable) {
            Log.w(TAG, "failed to clear WebView proxy", t)
        }
    }
}
