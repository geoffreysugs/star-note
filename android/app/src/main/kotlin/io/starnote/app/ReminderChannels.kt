package io.starnote.app

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Channel calls shared by the activity and the windowless background engine. */
object ReminderChannels {
    fun registerBackground(context: Context, messenger: BinaryMessenger, onDone: () -> Unit) {
        MethodChannel(messenger, "io.starnote/background")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> {
                        ReminderScheduler.sync(
                            context,
                            enabled = call.argument<Boolean>("enabled") ?: false,
                            reminders = call.argument<List<Map<*, *>>>("reminders")
                                ?: emptyList(),
                        )
                        result.success(null)
                    }
                    "deliveredIds" ->
                        result.success(ReminderNotifications.deliveredIds(context))
                    "done" -> {
                        result.success(null)
                        onDone()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    fun show(context: Context, call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<String>("id")
        val title = call.argument<String>("title")
        val body = call.argument<String>("body")
        if (id.isNullOrEmpty() || title == null || body == null) {
            result.error("invalid_args", "Missing id, title, or body", null)
            return
        }
        result.success(
            ReminderNotifications.post(
                context,
                id,
                title,
                body,
                call.argument<Boolean>("isSolarSafety") ?: false,
            ),
        )
    }
}
