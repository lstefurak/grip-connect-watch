package com.venturilogic.grip.wear

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.wear.ongoing.OngoingActivity
import androidx.wear.ongoing.Status

/**
 * Keeps the process running with the wrist down or another app in front, and puts an icon
 * on the watch face that leads back to the readout. It holds no Bluetooth state: the
 * stream still belongs to [LiveViewModel], which holds and releases this service.
 * The watchOS counterpart is WorkoutKeepAlive.swift.
 */
class StreamingService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            goForeground()
        } catch (e: RuntimeException) {
            // Refused by the system (missing permission, or no longer in front). Streaming
            // still works while the app is on screen.
            Log.w(TAG, "Could not enter the foreground", e)
            stopSelf()
        }
        // If the process dies the Bluetooth link dies with it, so there is nothing to restart.
        return START_NOT_STICKY
    }

    private fun goForeground() {
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Live reading", NotificationManager.IMPORTANCE_LOW),
        )
        val openApp = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_ongoing)
            .setContentTitle("Grip Connect")
            .setContentText(STATUS)
            .setCategory(NotificationCompat.CATEGORY_WORKOUT)
            .setContentIntent(openApp)
            .setOngoing(true)
        OngoingActivity.Builder(applicationContext, NOTIFICATION_ID, notification)
            .setStaticIcon(R.drawable.ic_ongoing)
            .setTouchIntent(openApp)
            .setStatus(Status.Builder().addTemplate(STATUS).build())
            .build()
            .apply(applicationContext)
        startForeground(NOTIFICATION_ID, notification.build(), ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
    }

    companion object {
        private const val TAG = "StreamingService"
        private const val CHANNEL_ID = "live"
        private const val NOTIFICATION_ID = 1
        private const val STATUS = "Reading force"

        /**
         * Call while the app is on screen; Android refuses it otherwise. Plain startService,
         * not startForegroundService: that one crashes the app if [release] comes before the
         * service has had a chance to run.
         */
        fun hold(context: Context) {
            try {
                context.startService(Intent(context, StreamingService::class.java))
            } catch (e: IllegalStateException) {
                Log.w(TAG, "Could not start", e)
            }
        }

        fun release(context: Context) {
            context.stopService(Intent(context, StreamingService::class.java))
        }
    }
}
