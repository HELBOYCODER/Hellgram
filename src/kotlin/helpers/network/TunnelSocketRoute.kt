package desu.inugram.helpers.network

import android.util.Log
import java.io.IOException
import java.net.InetSocketAddress
import java.net.Proxy
import java.net.ProxySelector
import java.net.SocketAddress
import java.net.URI

// helboy: route plain java.net.HttpURLConnection traffic (media3 DefaultHttpDataSource, used by
// Telegram's VideoPlayer/ExoPlayer for HLS + progressive streams) through the built-in tunnel's
// local HTTP port. WebView has its own override path in HelboyWebViewProxy; media3 does not read
// that one, which is why stream channels ignored the tunnel and failed on filtered networks.
//
// Android's HttpURLConnection consults ProxySelector.getDefault(), so installing a selector here
// covers every media3 request (playlist + each HLS segment) without touching ExoPlayer internals.
//
// P1-01: the selector FAILS CLOSED. It is only installed while the tunnel is the active route
// (see BuiltInTunnelHelper.installMediaRoute / onConnected / clearMediaRoute). `select()` never
// returns Proxy.NO_PROXY: if the tunnel port is missing or invalid the request is sent to a dead
// local port and fails, instead of silently going direct and bypassing Leak Guard.
object TunnelSocketRoute {
    private const val TAG = "InuTunnelRoute"
    private const val DEAD_PORT = 1

    @Volatile private var installed = false
    @Volatile private var port = 0
    private var previous: ProxySelector? = null

    @JvmStatic
    @Synchronized
    fun install(httpPort: Int) {
        if (httpPort <= 0 || httpPort > 65535) {
            Log.w(TAG, "ignoring invalid tunnel port $httpPort (selector unchanged)")
            return
        }
        if (installed) {
            port = httpPort
            return
        }
        previous = try {
            ProxySelector.getDefault()
        } catch (_: Throwable) {
            null
        }
        port = httpPort
        try {
            ProxySelector.setDefault(object : ProxySelector() {
                override fun select(uri: URI?): MutableList<Proxy> {
                    val p = port
                    // fail-closed: invalid port -> dead local proxy (connection refused), never direct
                    val target = if (p in 1..65535) p else DEAD_PORT
                    if (p !in 1..65535) Log.w(TAG, "tunnel route installed with invalid port $p — failing closed")
                    return mutableListOf(Proxy(Proxy.Type.HTTP, InetSocketAddress("127.0.0.1", target)))
                }

                override fun connectFailed(uri: URI?, sa: SocketAddress?, ioe: IOException?) {
                    Log.w(TAG, "tunnel proxy refused ${uri?.host} (${ioe?.message})")
                }
            })
            installed = true
            Log.i(TAG, "media traffic routed through tunnel http://127.0.0.1:$httpPort")
        } catch (t: Throwable) {
            installed = false
            Log.e(TAG, "unable to install tunnel proxy selector", t)
        }
    }

    @JvmStatic
    fun isInstalled(): Boolean = installed

    @JvmStatic
    fun currentPort(): Int = port

    @JvmStatic
    @Synchronized
    fun clear() {
        if (!installed) return
        installed = false
        port = 0
        try {
            ProxySelector.setDefault(previous)
        } catch (t: Throwable) {
            Log.w(TAG, "unable to restore proxy selector", t)
        }
        previous = null
        Log.i(TAG, "media traffic back to the default proxy selector")
    }
}
