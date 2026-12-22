package io.starnote.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Shows a scheduled reminder, and re-arms the alarms after a reboot. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> ReminderScheduler.restore(context)
            ReminderScheduler.ACTION_FIRE -> fire(context, intent)
        }
    }

    private fun fire(context: Context, intent: Intent) {
        val id = intent.data?.schemeSpecificPart ?: return
        val entry = ReminderScheduler.find(context, id) ?: return
        if (entry.optLong("expiresAtMs") <= System.currentTimeMillis() ||
            id in ReminderNotifications.deliveredIds(context)
        ) {
            return
        }
        ReminderNotifications.post(
            context,
            id,
            entry.optString("title"),
            entry.optString("body"),
            entry.optBoolean("isSolarSafety"),
        )
    }
}
