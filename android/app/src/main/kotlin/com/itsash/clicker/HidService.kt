package com.itsash.clicker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Foreground service (connectedDevice) that keeps the process, and so the HID link, alive while a
 * host is connected. Started when a host connects, stopped when it disconnects.
 */
class HidService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISCONNECT) {
            HidController.disconnect()
            if (!HidController.isConnected) stopSelf()
            return START_NOT_STICKY
        }
        val host = intent?.getStringExtra(EXTRA_HOST) ?: "host"
        val n = buildNotification(host)
        try {
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(NOTIFICATION_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
            } else {
                startForeground(NOTIFICATION_ID, n)
            }
        } catch (e: Exception) {
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun buildNotification(host: String): Notification {
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Connection", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), flags)
        val disconnect = PendingIntent.getService(
            this, 1, Intent(this, HidService::class.java).setAction(ACTION_DISCONNECT), flags
        )
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL) else Notification.Builder(this)
        return b.setSmallIcon(R.drawable.ic_stat_clicker)
            .setContentTitle("Clicker connected")
            .setContentText("Controlling $host")
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(Notification.Action.Builder(0, "Disconnect", disconnect).build())
            .build()
    }

    companion object {
        private const val CHANNEL = "clicker_connection"
        private const val NOTIFICATION_ID = 7
        private const val EXTRA_HOST = "host"
        private const val ACTION_DISCONNECT = "com.itsash.clicker.DISCONNECT"

        /** Starts the service for [host], or stops it when [host] is null. */
        fun sync(context: Context, host: String?) {
            val i = Intent(context, HidService::class.java)
            if (host == null) {
                context.stopService(i)
                return
            }
            try {
                i.putExtra(EXTRA_HOST, host)
                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(i) else context.startService(i)
            } catch (_: Exception) {
                // Background start not allowed: the link still works while the app is open.
            }
        }
    }
}
