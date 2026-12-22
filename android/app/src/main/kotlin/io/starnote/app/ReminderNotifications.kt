package io.starnote.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONArray

/**
 * Posts observing reminders, from the app, an alarm or the background job, and
 * remembers which IDs went out so none is sent twice.
 */
object ReminderNotifications {
    private const val REMINDER_CHANNEL_ID = "starnote_reminders"
    private const val SOLAR_SAFETY_CHANNEL_ID = "starnote_solar_safety"
    const val NOTIFICATION_TAG_ID = 0

    private const val PREFS = "starnote_reminder_schedule"
    private const val KEY_DELIVERED = "delivered"
    private const val MAX_DELIVERED = 300

    fun manager(context: Context): NotificationManager? =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager

    fun canPost(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        val manager = manager(context) ?: return false
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.N || manager.areNotificationsEnabled()
    }

    fun ensureChannels(context: Context, manager: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val remindersChannel = NotificationChannel(
            REMINDER_CHANNEL_ID,
            context.getString(R.string.notification_channel_reminders),
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = context.getString(R.string.notification_channel_reminders_desc)
        }
        val solarSafetyChannel = NotificationChannel(
            SOLAR_SAFETY_CHANNEL_ID,
            context.getString(R.string.notification_channel_solar_safety),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = context.getString(R.string.notification_channel_solar_safety_desc)
        }
        // Calling createNotificationChannels repeatedly safely updates
        // localized names/descriptions on locale changes while preserving the
        // fixed importance assigned when each channel was first created.
        manager.createNotificationChannels(listOf(remindersChannel, solarSafetyChannel))
    }

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    fun post(
        context: Context,
        id: String,
        title: String,
        body: String,
        isSolarSafety: Boolean,
    ): Boolean {
        if (!canPost(context)) {
            return false
        }
        val manager = manager(context) ?: return false
        ensureChannels(context, manager)
        val channelId = if (isSolarSafety) SOLAR_SAFETY_CHANNEL_ID else REMINDER_CHANNEL_ID

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = PendingIntent.getActivity(
            context,
            id.hashCode(),
            launchIntent,
            pendingIntentFlags(),
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channelId)
        } else {
            Notification.Builder(context)
                .setPriority(
                    if (isSolarSafety) Notification.PRIORITY_HIGH else Notification.PRIORITY_DEFAULT,
                )
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_star_note)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        return try {
            manager.notify(id, NOTIFICATION_TAG_ID, notification)
            recordDelivered(context, id)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun pendingIntentFlags(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

    @Synchronized
    fun deliveredIds(context: Context): List<String> {
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_DELIVERED, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            List(array.length()) { array.getString(it) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    private fun recordDelivered(context: Context, id: String) {
        // The test button reuses one ID and must keep working.
        if (id == "starnote-test-notification") {
            return
        }
        val ids = (deliveredIds(context) - id + id).takeLast(MAX_DELIVERED)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_DELIVERED, JSONArray(ids).toString())
            .apply()
    }
}
