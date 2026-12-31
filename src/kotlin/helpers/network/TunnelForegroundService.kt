package desu.inugram.helpers.network

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import desu.inugram.InuConfig
import org.telegram.messenger.FileLog
import org.telegram.messenger.NotificationCenter
import org.telegram.messenger.R
import org.telegram.ui.LaunchActivity

// entiny: keeps the tunnel engine alive when Telegram is backgrounded — without a foreground
// service Android freezes/kills the process minutes after leaving the app and the tunnel drops.
class TunnelForegroundService : Service(), NotificationCenter.NotificationCenterDelegate {

    companion object {
        private const val TAG = "InuTunnelFgs"
        private const val CHANNEL_ID = "inu_tunnel"
        private const val NOTIFICATION_ID = 42139

        @JvmStatic
        fun refresh(context: Context) {
            val want = InuConfig.BUILT_IN_TUNNEL.value && BuiltInTunnelHelper.isActive()
            val intent = Intent(context, TunnelForegroundService::class.java)
            try {
                if (want) {
                    if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
                } else {
                    context.stopService(intent)
                }
            } catch (e: SecurityException) {
                // P1-05: starting a FGS from background can be denied on Android 12+; never crash
                Log.w(TAG, "foreground service start denied", e)
                FileLog.e("TunnelForegroundService: start denied", e)
            } catch (e: IllegalStateException) {
                // includes ForegroundServiceStartNotAllowedException on Android 12+
                Log.w(TAG, "foreground service start not allowed", e)
                FileLog.e("TunnelForegroundService: start not allowed", e)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, getString(R.string.InuBuiltInTunnel), NotificationManager.IMPORTANCE_LOW)
            )
        }
        NotificationCenter.getGlobalInstance().addObserver(this, NotificationCenter.proxySettingsChanged)
    }

    override fun didReceivedNotification(id: Int, account: Int, vararg args: Any?) {
        if (!InuConfig.BUILT_IN_TUNNEL.value || !BuiltInTunnelHelper.isActive()) stopSelf()
        else try {
            postNotification()
        } catch (e: SecurityException) {
            Log.w(TAG, "startForeground denied in observer", e)
            stopSelf()
        } catch (e: IllegalStateException) {
            Log.w(TAG, "startForeground failed in observer", e)
            stopSelf()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!InuConfig.BUILT_IN_TUNNEL.value || !BuiltInTunnelHelper.isActive()) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        // P1-05: only promote to foreground once we know the tunnel is actually active, so no
        // transient notification flashes when refresh() races with a disconnect.
        try {
            postNotification()
        } catch (e: SecurityException) {
            Log.w(TAG, "startForeground denied", e)
            stopSelf(startId)
            return START_NOT_STICKY
        } catch (e: IllegalStateException) {
            Log.w(TAG, "startForeground not allowed", e)
            stopSelf(startId)
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    // Android 15+ (API 35): dataSync foreground services are capped at 6 hours per 24h. Without
    // this override the system raises ForegroundServiceDidNotStopInTimeException and crashes the
    // app. Shut the tunnel down cleanly and publish the new state instead.
    override fun onTimeout(startId: Int, fgsType: Int) {
        super.onTimeout(startId, fgsType)
        Log.w(TAG, "onTimeout(startId=$startId, fgsType=$fgsType) -> stopping tunnel")
        try {
            BuiltInTunnelHelper.onForegroundServiceTimeout()
        } catch (t: Throwable) {
            Log.e(TAG, "error while stopping tunnel after timeout", t)
        }
        stopSelf(startId)
    }

    override fun onDestroy() {
        NotificationCenter.getGlobalInstance().removeObserver(this, NotificationCenter.proxySettingsChanged)
        super.onDestroy()
    }

    private fun postNotification() {
        val launch = PendingIntent.getActivity(
            this, 0,
            Intent(this, LaunchActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val title = getString(R.string.InuBuiltInTunnel)
        val text = BuiltInTunnelHelper.stateText()
        val notification: Notification =
            if (Build.VERSION.SDK_INT >= 26) {
                Notification.Builder(this, CHANNEL_ID)
                    .setSmallIcon(R.drawable.inu_tabler_shield_lock)
                    .setContentTitle(title)
                    .setContentText(text)
                    .setOngoing(true)
                    .setOnlyAlertOnce(true)
                    .setContentIntent(launch)
                    .setCategory(Notification.CATEGORY_SERVICE)
                    .build()
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
                    .setSmallIcon(R.drawable.inu_tabler_shield_lock)
                    .setContentTitle(title)
                    .setContentText(text)
                    .setOngoing(true)
                    .setOnlyAlertOnce(true)
                    .setContentIntent(launch)
                    .build()
            }
        startForeground(NOTIFICATION_ID, notification)
    }
}
