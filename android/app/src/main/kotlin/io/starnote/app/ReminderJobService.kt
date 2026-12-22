package io.starnote.app

import android.app.job.JobParameters
import android.app.job.JobService
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/** Runs `reminderBackgroundMain` (reminder_background.dart) without a window. */
class ReminderJobService : JobService() {
    private val handler = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var timeout: Runnable? = null

    override fun onStartJob(params: JobParameters): Boolean {
        // While the app is on screen its own timer does this work.
        if (MainActivity.isVisible || engine != null) {
            return false
        }
        return try {
            start(params)
            true
        } catch (e: Exception) {
            android.util.Log.w("StarNote", "Background reminder check did not start", e)
            release()
            false
        }
    }

    private fun start(params: JobParameters) {
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(applicationContext)
        loader.ensureInitializationComplete(applicationContext, null)
        val created = FlutterEngine(applicationContext)
        engine = created
        val messenger = created.dartExecutor.binaryMessenger
        MethodChannel(messenger, "io.starnote/storage").setMethodCallHandler { call, result ->
            when (call.method) {
                "filesDir" -> result.success(filesDir.absolutePath)
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "io.starnote/notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermission" -> result.success(
                        if (ReminderNotifications.canPost(this)) "granted" else "denied",
                    )
                    "show" -> ReminderChannels.show(this, call, result)
                    else -> result.notImplemented()
                }
            }
        ReminderChannels.registerBackground(applicationContext, messenger) {
            // Destroy after the reply to "done" has left.
            handler.post { finish(params) }
        }
        // Without an activity nothing else tells Dart the phone's language.
        created.localizationPlugin.sendLocalesToFlutter(resources.configuration)
        timeout = Runnable { finish(params) }.also {
            handler.postDelayed(it, TIMEOUT_MS)
        }
        created.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "package:star_note/features/notify/reminder_background.dart",
                "reminderBackgroundMain",
            ),
        )
    }

    private fun finish(params: JobParameters) {
        if (engine != null) {
            release()
            jobFinished(params, false)
        }
    }

    private fun release() {
        timeout?.let(handler::removeCallbacks)
        timeout = null
        engine?.destroy()
        engine = null
    }

    override fun onStopJob(params: JobParameters): Boolean {
        release()
        return false
    }

    private companion object {
        const val TIMEOUT_MS = 4L * 60L * 1000L
    }
}
