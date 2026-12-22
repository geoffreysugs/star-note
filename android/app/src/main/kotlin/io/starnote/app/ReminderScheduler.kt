package io.starnote.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Reminders whose time is already known become exact alarms. A periodic job
 * re-runs the rules, which is how weather reminders arrive with the app closed.
 */
object ReminderScheduler {
    const val ACTION_FIRE = "io.starnote.app.REMINDER"
    private const val PREFS = "starnote_reminder_schedule"
    private const val KEY_PLAN = "plan"
    private const val JOB_ID = 4201
    private const val JOB_PERIOD_MS = 2L * 60L * 60L * 1000L

    fun sync(context: Context, enabled: Boolean, reminders: List<Map<*, *>>) {
        cancelAlarms(context)
        val plan = JSONArray()
        if (enabled) {
            for (reminder in reminders) {
                plan.put(JSONObject(reminder))
            }
        }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_PLAN, plan.toString())
            .apply()
        setAlarms(context, plan)

        val jobs = context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as? JobScheduler
            ?: return
        if (!enabled) {
            jobs.cancel(JOB_ID)
        } else if (jobs.allPendingJobs.none { it.id == JOB_ID }) {
            // Scheduled only once: scheduling again restarts the period.
            jobs.schedule(
                JobInfo.Builder(JOB_ID, ComponentName(context, ReminderJobService::class.java))
                    .setPeriodic(JOB_PERIOD_MS)
                    .setPersisted(true)
                    .build(),
            )
        }
    }

    /** Alarms do not survive a reboot or an app update. */
    fun restore(context: Context) {
        setAlarms(context, storedPlan(context))
    }

    fun find(context: Context, id: String): JSONObject? {
        val plan = storedPlan(context)
        return (0 until plan.length())
            .map { plan.getJSONObject(it) }
            .firstOrNull { it.optString("id") == id }
    }

    private fun storedPlan(context: Context): JSONArray {
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_PLAN, null)
        return try {
            JSONArray(raw ?: "[]")
        } catch (_: Exception) {
            JSONArray()
        }
    }

    private fun setAlarms(context: Context, plan: JSONArray) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val now = System.currentTimeMillis()
        for (i in 0 until plan.length()) {
            val entry = plan.getJSONObject(i)
            if (entry.optLong("expiresAtMs") <= now) {
                continue
            }
            val at = maxOf(entry.optLong("fireAtMs"), now)
            val intent = alarmIntent(context, entry.optString("id"))
            // An inexact alarm may fire up to an hour late, after a space
            // station pass is over.
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarms.canScheduleExactAlarms()
            if (exact && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
            } else {
                alarms.set(AlarmManager.RTC_WAKEUP, at, intent)
            }
        }
    }

    private fun cancelAlarms(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val plan = storedPlan(context)
        for (i in 0 until plan.length()) {
            alarms.cancel(alarmIntent(context, plan.getJSONObject(i).optString("id")))
        }
    }

    private fun alarmIntent(context: Context, id: String): PendingIntent {
        // The data URI is what makes each reminder's PendingIntent distinct.
        val intent = Intent(context, ReminderReceiver::class.java)
            .setAction(ACTION_FIRE)
            .setData(Uri.fromParts("starnote-reminder", id, null))
        return PendingIntent.getBroadcast(
            context,
            0,
            intent,
            ReminderNotifications.pendingIntentFlags(),
        )
    }
}
