package desu.inugram.ui.helboy

import android.content.Context
import android.graphics.Color
import android.net.Uri
import android.net.http.SslError
import android.view.View
import android.webkit.SslErrorHandler
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.Toast
import desu.inugram.helpers.helboy.HelboyPlayer
import desu.inugram.helpers.helboy.HelboyStore
import desu.inugram.helpers.helboy.HelboyWebViewProxy
import desu.inugram.helpers.network.BuiltInTunnelHelper
import org.telegram.messenger.AndroidUtilities
import org.telegram.messenger.LocaleController
import org.telegram.messenger.NotificationCenter
import org.telegram.messenger.R
import org.telegram.ui.ActionBar.ActionBar
import org.telegram.ui.ActionBar.BaseFragment
import org.telegram.ui.Components.LayoutHelper

// entiny: fullscreen in-app web player (bundled hls.js + Plyr); used for YouTube channels and as
// the fallback when native playback keeps failing. Assets are loaded from android_asset so the page
// still starts on a filtered network — the previous version pulled hls.js/Plyr from jsdelivr and
// showed a blank black screen when those CDNs were blocked.
class HelboyWebPlayerActivity(
    private val startUrl: String = "",
    private val titleText: CharSequence = "",
    private val channelId: String = "",
) : BaseFragment() {

    private var webView: WebView? = null

    // P1-10: bounded reload state — the old code reloaded every 1.5s forever on any error.
    private var reloadAttempts = 0
    private var reloadRunnable: Runnable? = null
    private var resumed = false
    private var lastTunnelActive: Boolean? = null
    private var sslBlocked = false

    private companion object {
        private const val MAX_RELOAD_ATTEMPTS = 3
    }

    // helboy: fallback when the bridge gets a bare URL (channel not in DB anymore)
    private fun fragmentPresentNative(url: String, name: String) {
        val webPage = "file:///android_asset/helboy_player/index.html"
        presentFragment(
            HelboyNativePlayerActivity(url, name, "$webPage#u=${Uri.encode(url)}&n=${Uri.encode(name)}"),
        )
    }

    // entiny: the WebView proxy override is cleared whenever the tunnel drops, so re-assert it and
    // reload once the tunnel is back instead of leaving a dead player on screen.
    private val proxyObserver = NotificationCenter.NotificationCenterDelegate { id, _, _ ->
        if (id != NotificationCenter.proxySettingsChanged) return@NotificationCenterDelegate
        val web = webView ?: return@NotificationCenterDelegate
        HelboyWebViewProxy.applyFromTunnel()
        // P1-10: only reload when the tunnel's active state actually flipped to connected, and only
        // while this screen is resumed (reloading on every proxy notification lost playback state).
        val active = BuiltInTunnelHelper.isActive()
        val changed = lastTunnelActive != active
        lastTunnelActive = active
        if (changed && active && resumed && !sslBlocked) {
            AndroidUtilities.runOnUIThread { web.reload() }
        }
    }

    override fun onFragmentCreate(): Boolean {
        lastTunnelActive = BuiltInTunnelHelper.isActive()
        NotificationCenter.getGlobalInstance().addObserver(proxyObserver, NotificationCenter.proxySettingsChanged)
        return super.onFragmentCreate()
    }

    override fun createView(context: Context): View {
        val container = FrameLayout(context)
        container.setBackgroundColor(Color.BLACK)
        actionBar.setTitle(titleText)
        actionBar.setActionBarMenuOnItemClick(object : ActionBar.ActionBarMenuOnItemClick() {
            override fun onItemClick(id: Int) {
                if (id == -1) finishFragment()
            }
        })

        HelboyWebViewProxy.applyFromTunnel()
        val web = WebView(context)
        web.settings.javaScriptEnabled = true
        web.settings.domStorageEnabled = true
        web.settings.mediaPlaybackRequiresUserGesture = false
        web.settings.allowFileAccess = true
        web.settings.setAllowUniversalAccessFromFileURLs(true)
        web.settings.useWideViewPort = true
        web.settings.loadWithOverviewMode = true
        web.setBackgroundColor(Color.BLACK)
        // helboy: JS bridge for the YouTube-style UI — the ★ button and the error screen's
        // "Native player" button call back into Telegram instead of dead-clicking in the WebView.
        web.addJavascriptInterface(object {
            @android.webkit.JavascriptInterface
            fun openNative(url: String, name: String) {
                AndroidUtilities.runOnUIThread {
                    // reuse playNative: it resolves the stream against the current channel DB entry
                    val ch = HelboyStore.findById(channelId)
                    if (ch != null && ch.hasStreams) {
                        HelboyPlayer.playNative(this@HelboyWebPlayerActivity, ch)
                    } else if (url.isNotBlank()) {
                        fragmentPresentNative(url, name)
                    }
                }
            }

            @android.webkit.JavascriptInterface
            fun toggleFavorite(v: String) {
                AndroidUtilities.runOnUIThread {
                    val ch = HelboyStore.findById(channelId) ?: return@runOnUIThread
                    HelboyStore.toggleFavorite(ch)
                }
            }
        }, "HelboyHost")
        web.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean = true

            override fun onPageFinished(view: WebView, url: String?) {
                // a page that loaded successfully resets the reload budget
                reloadAttempts = 0
            }

            // entiny: keep sub-resource failures from killing playback started over the tunnel, and
            // surface a retry instead of a silent black frame.
            override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
                if (request.isForMainFrame && !sslBlocked) scheduleReload()
            }

            override fun onReceivedHttpError(view: WebView, request: WebResourceRequest, response: WebResourceResponse) {
                if (!request.isForMainFrame) return
                // 4xx (404/403...) is not transient — don't retry it
                if (response.statusCode in 400..499) return
                if (response.statusCode >= 500) scheduleReload()
            }

            override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) {
                // P1-09: never proceed() on a certificate error — cancel and tell the user.
                handler.cancel()
                sslBlocked = true
                view.stopLoading()
                AndroidUtilities.runOnUIThread {
                    try {
                        Toast.makeText(view.context, LocaleController.getString(R.string.InuHelboySslError), Toast.LENGTH_LONG).show()
                    } catch (_: Throwable) {
                    }
                }
            }
        }
        webView = web
        container.addView(web, LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, LayoutHelper.MATCH_PARENT.toFloat()))
        web.loadUrl(startUrl)
        return container
    }

    // P1-10: exponential backoff (2s, 4s, 8s), at most MAX_RELOAD_ATTEMPTS retries.
    private fun scheduleReload() {
        val web = webView ?: return
        if (reloadRunnable != null) return
        if (reloadAttempts >= MAX_RELOAD_ATTEMPTS) return
        reloadAttempts++
        val delayMs = (2000L shl (reloadAttempts - 1)).coerceAtMost(8000L)
        val r = Runnable {
            reloadRunnable = null
            if (webView === web && !sslBlocked) web.loadUrl(startUrl)
        }
        reloadRunnable = r
        AndroidUtilities.runOnUIThread(r, delayMs)
    }

    override fun onPause() {
        resumed = false
        webView?.onPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        webView?.onResume()
    }

    override fun onFragmentDestroy() {
        super.onFragmentDestroy()
        resumed = false
        reloadRunnable?.let { AndroidUtilities.cancelRunOnUIThread(it) }
        reloadRunnable = null
        NotificationCenter.getGlobalInstance().removeObserver(proxyObserver, NotificationCenter.proxySettingsChanged)
        webView?.apply {
            stopLoading()
            destroy()
        }
        webView = null
    }
}
