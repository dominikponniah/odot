package com.dw.otda.reminders

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

/**
 * Rebuilds the reminder plan once a day, even when the app has not been opened.
 * The plan itself only covers 14 days; this keeps that window rolling while the
 * app is idle. The background isolate does the actual repository read and
 * scheduling through the same `odot://refresh` path as the widget.
 */
class ReminderRearmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        ReminderRearmScheduler.schedule(context)
        runCatching {
            HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("odot://refresh")).send()
        }
    }
}

object ReminderRearmScheduler {
    private const val REQUEST = 7117
    private const val DAY_MS = 24L * 60L * 60L * 1000L

    fun schedule(context: Context) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = PendingIntent.getBroadcast(
            context,
            REQUEST,
            Intent(context, ReminderRearmReceiver::class.java)
                .setAction("com.dw.otda.reminders.REARM"),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        // Inexact on purpose: this is a maintenance pass, not an alarm, and it
        // needs no exact-alarm grant under Play policy.
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + DAY_MS, pending)
    }
}
