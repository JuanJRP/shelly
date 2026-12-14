package io.github.juanjrp.shelly

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.IBinder

/** Keeps the process alive while SSH sessions are open, so Android does not kill them in the background. */
class SessionService : Service() {
    companion object {
        private const val CHANNEL = "sessions"
        private const val NOTIFICATION_ID = 1
        private const val EXTRA_TITLES = "titles"
        private const val EXTRA_TEXTS = "texts"
        private const val ALERTS = "alerts"
        private const val ACTION_DISCONNECT = "io.github.juanjrp.shelly.DISCONNECT"
        private var nextAlert = 100

        /** Set while the Flutter engine runs; it closes the sessions, which ends this service. */
        var onDisconnectAll: (() -> Unit)? = null

        /** A bell or a message from a program in a session that is not on screen. */
        fun alert(context: Context, title: String, body: String, channel: String) {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(ALERTS, channel, NotificationManager.IMPORTANCE_DEFAULT),
                )
            }
            val open = PendingIntent.getActivity(
                context,
                0,
                context.packageManager.getLaunchIntentForPackage(context.packageName),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, ALERTS)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }
            manager.notify(
                nextAlert++,
                builder
                    .setSmallIcon(R.drawable.ic_stat_shelly)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setContentIntent(open)
                    .setAutoCancel(true)
                    .build(),
            )
        }

        /** [texts] are the channel name, the title and the disconnect action, in the language of the app. */
        fun update(context: Context, titles: List<String>, texts: ArrayList<String>) {
            val intent = Intent(context, SessionService::class.java)
            if (titles.isEmpty()) {
                context.stopService(intent)
                return
            }
            intent.putStringArrayListExtra(EXTRA_TITLES, ArrayList(titles))
            intent.putStringArrayListExtra(EXTRA_TEXTS, texts)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISCONNECT) {
            onDisconnectAll?.invoke() ?: stopSelf()
            return START_NOT_STICKY
        }
        val titles = intent?.getStringArrayListExtra(EXTRA_TITLES).orEmpty().filter { it.isNotBlank() }
        val texts = intent?.getStringArrayListExtra(EXTRA_TEXTS) ?: arrayListOf("Sesiones abiertas", "Sesiones abiertas", "Desconectar")
        val notification = build(titles, texts)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    // Swiping the app away ends the sessions, as the user expects.
    override fun onTaskRemoved(rootIntent: Intent?) {
        stopSelf()
    }

    private fun build(titles: List<String>, texts: List<String>): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, texts[0], NotificationManager.IMPORTANCE_LOW),
            )
        }
        val open = PendingIntent.getActivity(
            this,
            0,
            packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val disconnect = PendingIntent.getService(
            this,
            1,
            Intent(this, SessionService::class.java).setAction(ACTION_DISCONNECT),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(this, CHANNEL) else Notification.Builder(this)
        return builder
            .setSmallIcon(R.drawable.ic_stat_shelly)
            .setContentTitle(texts[1])
            .setContentText(titles.joinToString(", "))
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(
                Notification.Action.Builder(
                    Icon.createWithResource(this, R.drawable.ic_stat_shelly),
                    texts[2],
                    disconnect,
                ).build(),
            )
            .build()
    }
}
