package io.starnote.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // App-private folder for user data (lib/features/location/app_storage.dart).
        // Done here instead of with a plugin: Windows plugin builds need
        // Developer Mode for symlinks.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "filesDir" -> result.success(filesDir.absolutePath)
                    else -> result.notImplemented()
                }
            }
    }
}
