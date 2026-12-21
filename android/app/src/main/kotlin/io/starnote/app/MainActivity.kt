package io.starnote.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.OpenableColumns
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import android.view.Surface
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.util.Arrays
import java.util.concurrent.atomic.AtomicBoolean
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    companion object {
        private const val REQ_CODE_LOCATION = 1042
        private const val REQ_CODE_EXPORT_DOCUMENT = 1043
        private const val REQ_CODE_PICK_IMAGE = 1044
        private const val REQ_CODE_PICK_SHARED_LIST = 1045
        private const val REQ_CODE_NOTIFICATIONS = 1046
        private const val PREFS_NOTIFICATIONS = "starnote_notifications"
        private const val KEY_NOTIF_ASKED_BEFORE = "asked_before"
        private const val REMINDER_CHANNEL_ID = "starnote_reminders"
        private const val SOLAR_SAFETY_CHANNEL_ID = "starnote_solar_safety"
        private const val NOTIFICATION_TAG_ID = 0
        // Matches JournalMediaStore.defaultMaxBytes on the Dart side.
        private const val MAX_IMPORT_BYTES = 40L * 1024L * 1024L
        // Matches SharedObservingList.maxImportBytes on the Dart side.
        private const val MAX_SHARED_LIST_BYTES = 4L * 1024L * 1024L
        private val SHARED_LIST_MIME_TYPES = arrayOf(
            "application/json",
            "text/csv",
            "text/comma-separated-values",
            "text/x-csv",
            "application/csv",
            "text/plain",
            "application/octet-stream",
        )
        private val IMAGE_EXTENSIONS = setOf("jpg", "jpeg", "png", "webp", "gif", "bmp")
        private const val PREFS_LOCATION = "starnote_location"
        private const val KEY_ASKED_BEFORE = "asked_before"
        private const val PREFS_SECURE = "starnote_secure_v1"
        private const val KEYSTORE_PROVIDER = "AndroidKeyStore"
        private const val SECURE_KEY_ALIAS = "io.starnote.app.secure.v1"
        private const val SECURE_CIPHER = "AES/GCM/NoPadding"
        private const val SECURE_BLOB_VERSION: Byte = 1
        private const val SECURE_GCM_TAG_BITS = 128
        private const val MAX_SECURE_UTF8_BYTES = 2560
        private val VALID_SECURE_KEY_REGEX = Regex("^[A-Za-z0-9._-]{1,128}$")
        private const val DEFAULT_TIMEOUT_MS = 15_000L
        private const val MIN_TIMEOUT_MS = 3_000L
        private const val MAX_TIMEOUT_MS = 30_000L
        private const val MAX_LAST_KNOWN_AGE_MS = 10L * 60L * 1000L
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var requestedWithRationale = false
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null
    private var requestedNotificationWithRationale = false
    private var activeLocationCancel: (() -> Unit)? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportBytes: ByteArray? = null
    private var pendingExportFileName: String? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingSharedListResult: MethodChannel.Result? = null
    private var pendingSharedListMaxBytes: Long = MAX_SHARED_LIST_BYTES
    private var orientationSensorManager: SensorManager? = null
    private var orientationListener: SensorEventListener? = null
    private var orientationSink: EventChannel.EventSink? = null
    private val rawRotationMatrix = FloatArray(9)
    private val remappedRotationMatrix = FloatArray(9)
    private val lastAccelValues = FloatArray(3)
    private val lastMagValues = FloatArray(3)
    private var hasAccelValues = false
    private var hasMagValues = false
    private var lastAccelAccuracy = SensorManager.SENSOR_STATUS_UNRELIABLE
    private var lastMagAccuracy = SensorManager.SENSOR_STATUS_UNRELIABLE
    private var lastOrientationEmitMs = 0L
    private var currentDeclinationDeg: Double? = null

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

        // On-demand device GPS for observing sites (lib/core/geo/device_location.dart).
        // Implemented directly on Android's LocationManager so no Flutter plugin
        // is required and no background location is ever accessed.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/location")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermission" -> result.success(
                        if (hasLocationPermission()) "granted" else "denied",
                    )
                    "requestPermission" -> handleRequestPermission(result)
                    "getCurrentPosition" -> {
                        val timeoutMs = (call.argument<Number>("timeoutMs")?.toLong()
                            ?: DEFAULT_TIMEOUT_MS).coerceIn(MIN_TIMEOUT_MS, MAX_TIMEOUT_MS)
                        handleGetCurrentPosition(timeoutMs, result)
                    }
                    "openAppSettings" -> result.success(openAppSettings())
                    "openLocationSettings" -> result.success(openLocationSettings())
                    else -> result.notImplemented()
                }
            }

        // Validated external HTTPS link launcher (lib/core/update/external_link.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/links")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openExternalUrl" -> {
                        val rawUrl = call.argument<String>("url")?.trim()
                        result.success(openExternalHttpsUrl(rawUrl))
                    }
                    else -> result.notImplemented()
                }
            }

        // Storage Access Framework (ACTION_CREATE_DOCUMENT) exporter so Android
        // users can save CSV/PDF files to any accessible folder without storage
        // permissions (lib/core/export/export_writer.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/export")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveDocument" -> {
                        val fileName = call.argument<String>("fileName")?.trim()
                        val mimeType = call.argument<String>("mimeType")?.trim()
                        val bytes = call.argument<ByteArray>("bytes")
                        if (fileName.isNullOrEmpty() || mimeType.isNullOrEmpty() || bytes == null) {
                            result.error("invalid_args", "Missing fileName, mimeType, or bytes", null)
                        } else {
                            handleSaveDocument(fileName, mimeType, bytes, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // Journal photo picker (lib/features/journal/journal_media.dart). Uses
        // ACTION_OPEN_DOCUMENT so no storage permission is needed; the picked
        // image is copied to cacheDir and Dart moves it into journal_media.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/media")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickImage" -> handlePickImage(result)
                    "pickSharedList" -> {
                        val maxBytes = (call.argument<Number>("maxBytes")?.toLong()
                            ?: MAX_SHARED_LIST_BYTES).coerceIn(1L, MAX_SHARED_LIST_BYTES)
                        handlePickSharedList(maxBytes, result)
                    }
                    else -> result.notImplemented()
                }
            }

        // Encrypted key-value storage backed by Android Keystore (AES-256-GCM)
        // for API keys and auth tokens (lib/core/secure/android_keystore_storage.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/secure_storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "write" -> handleSecureWrite(
                        call.argument<String>("key"),
                        call.argument<String>("value"),
                        result,
                    )
                    "read" -> handleSecureRead(call.argument<String>("key"), result)
                    "containsKey" -> handleSecureContainsKey(call.argument<String>("key"), result)
                    "delete" -> handleSecureDelete(call.argument<String>("key"), result)
                    else -> result.notImplemented()
                }
            }

        // Device orientation sensor stream (gyroscope + compass fused) for sky
        // pointing (lib/core/sensors/orientation_sensor.dart).
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/orientation")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    stopOrientationUpdates()
                    if (events == null) return
                    startOrientationUpdates(arguments, events)
                }

                override fun onCancel(arguments: Any?) {
                    stopOrientationUpdates()
                }
            })

        // Keep the screen awake while actively aiming at the sky or scanning
        // the horizon (lib/core/sensors/screen_keep_awake.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/screen")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "keepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // Local observing reminders backed by Android NotificationManager and
        // NotificationChannel (lib/core/notify/android_notification_dispatcher.dart).
        notificationManager()?.let(::ensureNotificationChannels)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.starnote/notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermission" -> result.success(notificationPermissionStatus())
                    "requestPermission" -> handleRequestNotificationPermission(result)
                    "show" -> handleShowNotification(
                        id = call.argument<String>("id"),
                        title = call.argument<String>("title"),
                        body = call.argument<String>("body"),
                        isSolarSafety = call.argument<Boolean>("isSolarSafety") ?: false,
                        result = result,
                    )
                    "cancel" -> {
                        val id = call.argument<String>("id")
                        if (!id.isNullOrEmpty()) {
                            notificationManager()?.cancel(id, NOTIFICATION_TAG_ID)
                        }
                        result.success(null)
                    }
                    "cancelAll" -> {
                        notificationManager()?.cancelAll()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun computeDeclinationDeg(arguments: Any?): Double? {
        val map = arguments as? Map<*, *> ?: return null
        val lat = (map["latitudeDeg"] as? Number)?.toDouble() ?: return null
        val lon = (map["longitudeDeg"] as? Number)?.toDouble() ?: return null
        val elev = (map["elevationM"] as? Number)?.toDouble() ?: 0.0
        if (!lat.isFinite() || !lon.isFinite() || !elev.isFinite()) return null
        if (lat < -90.0 || lat > 90.0 || lon < -180.0 || lon > 180.0) return null
        return try {
            val field = GeomagneticField(
                lat.toFloat(),
                lon.toFloat(),
                elev.toFloat(),
                System.currentTimeMillis(),
            )
            val decl = field.declination.toDouble()
            if (decl.isFinite()) decl else null
        } catch (_: Exception) {
            null
        }
    }

    private fun startOrientationUpdates(arguments: Any?, events: EventChannel.EventSink) {
        val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        if (manager == null) {
            events.error("unavailable", "SensorManager unavailable", null)
            return
        }
        orientationSensorManager = manager
        orientationSink = events
        lastOrientationEmitMs = 0L
        hasAccelValues = false
        hasMagValues = false
        currentDeclinationDeg = computeDeclinationDeg(arguments)

        val rotationVector = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rotationVector != null) {
            val listener = createRotationVectorListener("rotation_vector")
            orientationListener = listener
            manager.registerListener(listener, rotationVector, SensorManager.SENSOR_DELAY_UI)
            return
        }

        val geoRotationVector = manager.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        if (geoRotationVector != null) {
            val listener = createRotationVectorListener("geomagnetic_rotation_vector")
            orientationListener = listener
            manager.registerListener(listener, geoRotationVector, SensorManager.SENSOR_DELAY_UI)
            return
        }

        val accel = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val mag = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (accel != null && mag != null) {
            val listener = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent) {
                    when (event.sensor.type) {
                        Sensor.TYPE_ACCELEROMETER -> {
                            System.arraycopy(event.values, 0, lastAccelValues, 0, 3)
                            lastAccelAccuracy = event.accuracy
                            hasAccelValues = true
                        }
                        Sensor.TYPE_MAGNETIC_FIELD -> {
                            System.arraycopy(event.values, 0, lastMagValues, 0, 3)
                            lastMagAccuracy = event.accuracy
                            hasMagValues = true
                        }
                    }
                    if (!hasAccelValues || !hasMagValues) return
                    val ok = SensorManager.getRotationMatrix(
                        rawRotationMatrix,
                        null,
                        lastAccelValues,
                        lastMagValues,
                    )
                    if (!ok) return
                    val accuracy = minOf(lastAccelAccuracy, lastMagAccuracy)
                    emitRemappedOrientation(accuracy, "accel_magnetometer")
                }

                override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {
                    when (sensor.type) {
                        Sensor.TYPE_ACCELEROMETER -> lastAccelAccuracy = accuracy
                        Sensor.TYPE_MAGNETIC_FIELD -> lastMagAccuracy = accuracy
                    }
                }
            }
            orientationListener = listener
            manager.registerListener(listener, accel, SensorManager.SENSOR_DELAY_UI)
            manager.registerListener(listener, mag, SensorManager.SENSOR_DELAY_UI)
            return
        }

        orientationSink = null
        currentDeclinationDeg = null
        events.error("unavailable", "No orientation sensor available", null)
    }

    private fun createRotationVectorListener(sourceName: String): SensorEventListener {
        var currentAccuracy = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
        return object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                currentAccuracy = event.accuracy
                SensorManager.getRotationMatrixFromVector(rawRotationMatrix, event.values)
                emitRemappedOrientation(currentAccuracy, sourceName)
            }

            override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {
                currentAccuracy = accuracy
            }
        }
    }

    private fun emitRemappedOrientation(accuracy: Int, sourceName: String) {
        val nowMs = SystemClock.elapsedRealtime()
        if (nowMs - lastOrientationEmitMs < 33L) return
        val sink = orientationSink ?: return

        val rotation = currentDisplayRotation()
        val (axisX, axisY) = when (rotation) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_180 -> SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val remapped = if (axisX == SensorManager.AXIS_X && axisY == SensorManager.AXIS_Y) {
            rawRotationMatrix
        } else {
            SensorManager.remapCoordinateSystem(
                rawRotationMatrix,
                axisX,
                axisY,
                remappedRotationMatrix,
            )
            remappedRotationMatrix
        }

        lastOrientationEmitMs = nowMs
        val list = ArrayList<Double>(9)
        for (i in 0 until 9) {
            list.add(remapped[i].toDouble())
        }
        val payload = HashMap<String, Any?>(5)
        payload["matrix"] = list
        payload["accuracy"] = accuracy
        payload["source"] = sourceName
        payload["timestampMs"] = System.currentTimeMillis()
        currentDeclinationDeg?.let { payload["declinationDeg"] = it }
        sink.success(payload)
    }

    @Suppress("DEPRECATION")
    private fun currentDisplayRotation(): Int {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                display?.rotation ?: Surface.ROTATION_0
            } else {
                val wm = getSystemService(Context.WINDOW_SERVICE) as? WindowManager
                wm?.defaultDisplay?.rotation ?: Surface.ROTATION_0
            }
        } catch (_: Exception) {
            Surface.ROTATION_0
        }
    }

    private fun stopOrientationUpdates() {
        val listener = orientationListener
        if (listener != null) {
            orientationSensorManager?.unregisterListener(listener)
        }
        orientationListener = null
        orientationSink = null
        currentDeclinationDeg = null
    }

    private fun handlePickSharedList(maxBytes: Long, result: MethodChannel.Result) {
        if (pendingSharedListResult != null) {
            result.error("busy", "A file picker is already open", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, SHARED_LIST_MIME_TYPES)
        }
        pendingSharedListResult = result
        pendingSharedListMaxBytes = maxBytes
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_CODE_PICK_SHARED_LIST)
        } catch (e: Exception) {
            pendingSharedListResult = null
            result.error("unavailable", e.message ?: "Could not open file picker", null)
        }
    }

    private fun finishPickSharedList(
        callback: MethodChannel.Result,
        maxBytes: Long,
        uri: Uri?,
    ) {
        if (uri == null) {
            callback.success(null)
            return
        }
        Thread {
            try {
                val input = contentResolver.openInputStream(uri)
                    ?: throw java.io.IOException("Unable to open selected file")
                val out = java.io.ByteArrayOutputStream()
                var total = 0L
                var tooLarge = false
                input.use { inp ->
                    val buf = ByteArray(64 * 1024)
                    while (true) {
                        val n = inp.read(buf)
                        if (n < 0) break
                        total += n
                        if (total > maxBytes) {
                            tooLarge = true
                            break
                        }
                        out.write(buf, 0, n)
                    }
                }
                if (tooLarge) {
                    mainHandler.post {
                        callback.error("too_large", "Selected file exceeds maximum size", null)
                    }
                    return@Thread
                }
                val displayName = queryDisplayName(uri) ?: ""
                val bytes = out.toByteArray()
                mainHandler.post {
                    callback.success(
                        mapOf(
                            "name" to displayName,
                            "bytes" to bytes,
                        ),
                    )
                }
            } catch (e: SecurityException) {
                mainHandler.post {
                    callback.error("access_denied", e.message ?: "Access denied", null)
                }
            } catch (e: Exception) {
                mainHandler.post {
                    callback.error("read_failed", e.message ?: "Could not read file", null)
                }
            }
        }.start()
    }

    private fun handlePickImage(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("busy", "A photo picker is already open", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
        }
        pendingPickResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_CODE_PICK_IMAGE)
        } catch (e: Exception) {
            pendingPickResult = null
            result.error("unavailable", e.message ?: "Could not open photo picker", null)
        }
    }

    private fun imageExtension(uri: Uri): String? {
        val name = queryDisplayName(uri)
        val fromName = name?.substringAfterLast('.', "")?.lowercase()
        if (!fromName.isNullOrEmpty() && fromName in IMAGE_EXTENSIONS) {
            return fromName
        }
        return when (contentResolver.getType(uri)?.lowercase()) {
            "image/jpeg", "image/jpg" -> "jpg"
            "image/png" -> "png"
            "image/webp" -> "webp"
            "image/gif" -> "gif"
            "image/bmp", "image/x-ms-bmp" -> "bmp"
            else -> null
        }
    }

    private fun finishPickImage(callback: MethodChannel.Result, uri: Uri?) {
        if (uri == null) {
            callback.success(null)
            return
        }
        Thread {
            try {
                val ext = imageExtension(uri)
                if (ext == null) {
                    mainHandler.post {
                        callback.error("unsupported_type", "Unsupported image type", null)
                    }
                    return@Thread
                }
                val dir = java.io.File(cacheDir, "journal_import")
                if (!dir.exists() && !dir.mkdirs()) {
                    throw java.io.IOException("Cannot create import folder")
                }
                val target = java.io.File(dir, "pick-${System.currentTimeMillis()}.$ext")
                var total = 0L
                var tooLarge = false
                val input = contentResolver.openInputStream(uri)
                    ?: throw java.io.IOException("Unable to open picked image")
                input.use { inp ->
                    target.outputStream().use { out ->
                        val buf = ByteArray(64 * 1024)
                        while (true) {
                            val n = inp.read(buf)
                            if (n < 0) break
                            total += n
                            if (total > MAX_IMPORT_BYTES) {
                                tooLarge = true
                                break
                            }
                            out.write(buf, 0, n)
                        }
                    }
                }
                if (tooLarge) {
                    target.delete()
                    mainHandler.post {
                        callback.error("too_large", "Picked image is too large", null)
                    }
                    return@Thread
                }
                mainHandler.post {
                    callback.success(
                        mapOf(
                            "path" to target.absolutePath,
                            "temporary" to true,
                        ),
                    )
                }
            } catch (e: SecurityException) {
                mainHandler.post {
                    callback.error("access_denied", e.message ?: "Access denied", null)
                }
            } catch (e: Exception) {
                mainHandler.post {
                    callback.error("read_failed", e.message ?: "Could not read image", null)
                }
            }
        }.start()
    }

    override fun onDestroy() {
        window?.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        stopOrientationUpdates()
        activeLocationCancel?.invoke()
        activeLocationCancel = null
        pendingPermissionResult = null
        requestedWithRationale = false
        pendingNotificationPermissionResult = null
        requestedNotificationWithRationale = false
        pendingExportResult = null
        pendingExportBytes = null
        pendingExportFileName = null
        pendingPickResult = null
        pendingSharedListResult = null
        pendingSharedListMaxBytes = MAX_SHARED_LIST_BYTES
        super.onDestroy()
    }

    private fun openExternalHttpsUrl(rawUrl: String?): Boolean {
        if (rawUrl.isNullOrBlank() || rawUrl.any { it.isWhitespace() }) {
            return false
        }
        val uri = try {
            Uri.parse(rawUrl)
        } catch (_: Exception) {
            return false
        }
        if (!uri.scheme.equals("https", ignoreCase = true) || uri.host.isNullOrBlank()) {
            return false
        }
        return try {
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun hasFinePermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        return checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun hasCoarsePermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        return checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun hasLocationPermission(): Boolean = hasFinePermission() || hasCoarsePermission()

    private fun handleRequestPermission(result: MethodChannel.Result) {
        if (hasLocationPermission()) {
            result.success("granted")
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success("granted")
            return
        }
        if (pendingPermissionResult != null) {
            result.error("busy", "A location permission request is already in progress", null)
            return
        }
        pendingPermissionResult = result
        requestedWithRationale =
            shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_FINE_LOCATION) ||
            shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_COARSE_LOCATION)
        requestPermissions(
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            ),
            REQ_CODE_LOCATION,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_CODE_NOTIFICATIONS) {
            handleNotificationPermissionResult(grantResults)
            return
        }
        if (requestCode != REQ_CODE_LOCATION) {
            return
        }
        val callback = pendingPermissionResult ?: return
        pendingPermissionResult = null
        val rationaleBefore = requestedWithRationale
        requestedWithRationale = false
        if (grantResults.isEmpty()) {
            // Dialog was interrupted or cancelled before the user answered.
            callback.success("denied")
            return
        }
        val prefs = getSharedPreferences(PREFS_LOCATION, Context.MODE_PRIVATE)
        val askedBefore = prefs.getBoolean(KEY_ASKED_BEFORE, false)
        prefs.edit().putBoolean(KEY_ASKED_BEFORE, true).apply()
        if (hasLocationPermission()) {
            callback.success("granted")
            return
        }
        val rationaleAfter = Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && (
            shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_FINE_LOCATION) ||
            shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_COARSE_LOCATION)
        )
        val permanentlyDenied = !rationaleAfter && (rationaleBefore || askedBefore)
        callback.success(if (permanentlyDenied) "permanentlyDenied" else "denied")
    }

    @SuppressLint("MissingPermission")
    private fun handleGetCurrentPosition(timeoutMs: Long, result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            result.error("permission_denied", "Location permission is not granted", null)
            return
        }
        val locationManager = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (locationManager == null) {
            result.error("unavailable", "Location service is unavailable", null)
            return
        }
        val locationEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            locationManager.isLocationEnabled
        } else {
            locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }
        if (!locationEnabled) {
            result.error("service_disabled", "Location services are turned off", null)
            return
        }

        val allProviders = locationManager.allProviders
        val candidateProviders = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            allProviders.contains(LocationManager.FUSED_PROVIDER) &&
            locationManager.isProviderEnabled(LocationManager.FUSED_PROVIDER)
        ) {
            candidateProviders.add(LocationManager.FUSED_PROVIDER)
        }
        if (hasFinePermission() &&
            allProviders.contains(LocationManager.GPS_PROVIDER) &&
            locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER)
        ) {
            candidateProviders.add(LocationManager.GPS_PROVIDER)
        }
        if (allProviders.contains(LocationManager.NETWORK_PROVIDER) &&
            locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        ) {
            candidateProviders.add(LocationManager.NETWORK_PROVIDER)
        }

        if (candidateProviders.isEmpty()) {
            result.error("service_disabled", "No enabled location provider is available", null)
            return
        }

        // Cancel any previous in-flight request before starting a new one.
        activeLocationCancel?.invoke()
        activeLocationCancel = null

        val completed = AtomicBoolean(false)
        lateinit var listener: LocationListener
        lateinit var timeoutRunnable: Runnable

        fun cleanup() {
            mainHandler.removeCallbacks(timeoutRunnable)
            try {
                locationManager.removeUpdates(listener)
            } catch (_: SecurityException) {
                // Permission revoked mid-request; nothing more to remove.
            } catch (_: Exception) {
                // Ignore provider teardown errors.
            }
            activeLocationCancel = null
        }

        fun finishSuccess(location: Location) {
            if (!completed.compareAndSet(false, true)) {
                return
            }
            cleanup()
            result.success(locationToMap(location))
        }

        fun finishError(code: String, message: String) {
            if (!completed.compareAndSet(false, true)) {
                return
            }
            cleanup()
            result.error(code, message, null)
        }

        listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (location.latitude.isFinite() && location.longitude.isFinite()) {
                    finishSuccess(location)
                }
            }

            @Deprecated("Deprecated in Java")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {
                // Overridden for API 23-28 compatibility so the runtime never throws
                // AbstractMethodError when an older provider emits status callbacks.
            }

            override fun onProviderEnabled(provider: String) {}

            override fun onProviderDisabled(provider: String) {}
        }

        timeoutRunnable = Runnable {
            val fallback = bestRecentLastKnownLocation(locationManager, candidateProviders)
            if (fallback != null) {
                finishSuccess(fallback)
            } else {
                finishError("timeout", "Location request timed out")
            }
        }

        activeLocationCancel = {
            finishError("unavailable", "Location request cancelled")
        }

        var registered = 0
        for (provider in candidateProviders) {
            try {
                locationManager.requestLocationUpdates(
                    provider,
                    0L,
                    0f,
                    listener,
                    Looper.getMainLooper(),
                )
                registered++
            } catch (_: SecurityException) {
                // Provider requires finer permission than granted; try the next one.
            } catch (_: IllegalArgumentException) {
                // Provider became unavailable; try the next one.
            }
        }

        if (registered == 0) {
            val fallback = bestRecentLastKnownLocation(locationManager, candidateProviders)
            if (fallback != null) {
                finishSuccess(fallback)
            } else {
                finishError("service_disabled", "No usable location provider is available")
            }
            return
        }

        mainHandler.postDelayed(timeoutRunnable, timeoutMs)
    }

    @SuppressLint("MissingPermission")
    private fun bestRecentLastKnownLocation(
        locationManager: LocationManager,
        providers: List<String>,
    ): Location? {
        val nowMs = System.currentTimeMillis()
        var best: Location? = null
        for (provider in providers) {
            val loc = try {
                locationManager.getLastKnownLocation(provider)
            } catch (_: SecurityException) {
                null
            } catch (_: IllegalArgumentException) {
                null
            } ?: continue
            if (!loc.latitude.isFinite() || !loc.longitude.isFinite()) {
                continue
            }
            if (nowMs - loc.time > MAX_LAST_KNOWN_AGE_MS) {
                continue
            }
            if (best == null || loc.time > best.time) {
                best = loc
            }
        }
        return best
    }

    private fun locationToMap(location: Location): Map<String, Any?> {
        val map = HashMap<String, Any?>()
        map["latitude"] = location.latitude
        map["longitude"] = location.longitude
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
            location.hasMslAltitude() &&
            location.mslAltitudeMeters.isFinite()
        ) {
            map["altitude"] = location.mslAltitudeMeters
            map["altitudeIsEllipsoidal"] = false
        } else if (location.hasAltitude() && location.altitude.isFinite()) {
            map["altitude"] = location.altitude
            map["altitudeIsEllipsoidal"] = true
        }
        if (location.hasAccuracy() && location.accuracy.isFinite() && location.accuracy >= 0f) {
            map["accuracy"] = location.accuracy.toDouble()
        }
        map["approximate"] = !hasFinePermission()
        return map
    }

    private fun notificationManager(): NotificationManager? =
        getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager

    private fun areNotificationsEnabled(): Boolean {
        val manager = notificationManager() ?: return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            manager.areNotificationsEnabled()
        } else {
            true
        }
    }

    private fun hasPostNotificationsPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true
        }
        return checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun notificationPermissionStatus(): String {
        if (!hasPostNotificationsPermission()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val prefs = getSharedPreferences(PREFS_NOTIFICATIONS, Context.MODE_PRIVATE)
                val askedBefore = prefs.getBoolean(KEY_NOTIF_ASKED_BEFORE, false)
                val showRationale =
                    shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
                if (askedBefore && !showRationale) {
                    return "permanentlyDenied"
                }
            }
            return "denied"
        }
        return if (areNotificationsEnabled()) "granted" else "permanentlyDenied"
    }

    private fun handleRequestNotificationPermission(result: MethodChannel.Result) {
        if (hasPostNotificationsPermission()) {
            result.success(if (areNotificationsEnabled()) "granted" else "permanentlyDenied")
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(if (areNotificationsEnabled()) "granted" else "permanentlyDenied")
            return
        }
        if (pendingNotificationPermissionResult != null) {
            result.error("busy", "A notification permission request is already in progress", null)
            return
        }
        pendingNotificationPermissionResult = result
        requestedNotificationWithRationale =
            shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQ_CODE_NOTIFICATIONS,
        )
    }

    private fun handleNotificationPermissionResult(grantResults: IntArray) {
        val callback = pendingNotificationPermissionResult ?: return
        pendingNotificationPermissionResult = null
        val rationaleBefore = requestedNotificationWithRationale
        requestedNotificationWithRationale = false
        if (grantResults.isEmpty()) {
            callback.success("denied")
            return
        }
        val prefs = getSharedPreferences(PREFS_NOTIFICATIONS, Context.MODE_PRIVATE)
        val askedBefore = prefs.getBoolean(KEY_NOTIF_ASKED_BEFORE, false)
        prefs.edit().putBoolean(KEY_NOTIF_ASKED_BEFORE, true).apply()
        if (hasPostNotificationsPermission()) {
            callback.success(if (areNotificationsEnabled()) "granted" else "permanentlyDenied")
            return
        }
        val rationaleAfter = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        val permanentlyDenied = !rationaleAfter && (rationaleBefore || askedBefore)
        callback.success(if (permanentlyDenied) "permanentlyDenied" else "denied")
    }

    private fun ensureNotificationChannels(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val remindersChannel = NotificationChannel(
            REMINDER_CHANNEL_ID,
            getString(R.string.notification_channel_reminders),
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = getString(R.string.notification_channel_reminders_desc)
        }
        val solarSafetyChannel = NotificationChannel(
            SOLAR_SAFETY_CHANNEL_ID,
            getString(R.string.notification_channel_solar_safety),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = getString(R.string.notification_channel_solar_safety_desc)
        }
        // Calling createNotificationChannels repeatedly safely updates
        // localized names/descriptions on locale changes while preserving the
        // fixed importance assigned when each channel was first created.
        manager.createNotificationChannels(listOf(remindersChannel, solarSafetyChannel))
    }

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    private fun handleShowNotification(
        id: String?,
        title: String?,
        body: String?,
        isSolarSafety: Boolean,
        result: MethodChannel.Result,
    ) {
        if (id.isNullOrEmpty() || title == null || body == null) {
            result.error("invalid_args", "Missing id, title, or body", null)
            return
        }
        if (!hasPostNotificationsPermission() || !areNotificationsEnabled()) {
            result.success(false)
            return
        }
        val manager = notificationManager()
        if (manager == null) {
            result.success(false)
            return
        }
        ensureNotificationChannels(manager)
        val resolvedChannelId = if (isSolarSafety) {
            SOLAR_SAFETY_CHANNEL_ID
        } else {
            REMINDER_CHANNEL_ID
        }

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = PendingIntent.getActivity(this, 0, launchIntent, pendingFlags)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, resolvedChannelId)
        } else {
            Notification.Builder(this)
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

        try {
            manager.notify(id, NOTIFICATION_TAG_ID, notification)
            result.success(true)
        } catch (_: SecurityException) {
            result.success(false)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun openAppSettings(): Boolean = try {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        startActivity(intent)
        true
    } catch (_: Exception) {
        false
    }

    private fun openLocationSettings(): Boolean = try {
        startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
        true
    } catch (_: Exception) {
        false
    }

    private fun handleSaveDocument(
        fileName: String,
        mimeType: String,
        bytes: ByteArray,
        result: MethodChannel.Result,
    ) {
        if (pendingExportResult != null) {
            result.error("busy", "An export operation is already in progress", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mimeType
            putExtra(Intent.EXTRA_TITLE, fileName)
        }
        pendingExportResult = result
        pendingExportBytes = bytes
        pendingExportFileName = fileName
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_CODE_EXPORT_DOCUMENT)
        } catch (e: Exception) {
            pendingExportResult = null
            pendingExportBytes = null
            pendingExportFileName = null
            result.error("unavailable", e.message ?: "Could not open document picker", null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_CODE_PICK_IMAGE) {
            val pickCallback = pendingPickResult ?: return
            pendingPickResult = null
            val picked = if (resultCode == Activity.RESULT_OK) data?.data else null
            finishPickImage(pickCallback, picked)
            return
        }
        if (requestCode == REQ_CODE_PICK_SHARED_LIST) {
            val listCallback = pendingSharedListResult ?: return
            val maxBytes = pendingSharedListMaxBytes
            pendingSharedListResult = null
            pendingSharedListMaxBytes = MAX_SHARED_LIST_BYTES
            val picked = if (resultCode == Activity.RESULT_OK) data?.data else null
            finishPickSharedList(listCallback, maxBytes, picked)
            return
        }
        if (requestCode != REQ_CODE_EXPORT_DOCUMENT) {
            return
        }
        val callback = pendingExportResult ?: return
        val bytes = pendingExportBytes
        val fallbackName = pendingExportFileName ?: ""
        pendingExportResult = null
        pendingExportBytes = null
        pendingExportFileName = null

        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null || bytes == null) {
            callback.success(null)
            return
        }

        Thread {
            try {
                val stream = try {
                    contentResolver.openOutputStream(uri, "wt")
                } catch (_: Exception) {
                    null
                } ?: contentResolver.openOutputStream(uri, "w")
                    ?: throw java.io.IOException("Unable to open destination stream")
                stream.use { out ->
                    out.write(bytes)
                    out.flush()
                }
                val displayName = queryDisplayName(uri) ?: fallbackName
                mainHandler.post {
                    callback.success(
                        mapOf(
                            "uri" to uri.toString(),
                            "displayName" to displayName,
                        ),
                    )
                }
            } catch (e: SecurityException) {
                mainHandler.post {
                    callback.error("access_denied", e.message ?: "Access denied", null)
                }
            } catch (e: Exception) {
                mainHandler.post {
                    callback.error("write_failed", e.message ?: "Could not write document", null)
                }
            }
        }.start()
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        if (idx >= 0) cursor.getString(idx) else null
                    } else {
                        null
                    }
                }
        } catch (_: Exception) {
            null
        }
    }

    private fun handleSecureWrite(key: String?, value: String?, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.error("unsupported", "Android Keystore AES-GCM requires API 23+", null)
            return
        }
        if (key == null || !VALID_SECURE_KEY_REGEX.matches(key)) {
            result.error("invalid_key", "Invalid secure storage key", null)
            return
        }
        if (value == null) {
            result.error("platform_error", "Missing value", null)
            return
        }
        val plainBytes = value.toByteArray(Charsets.UTF_8)
        if (plainBytes.size > MAX_SECURE_UTF8_BYTES) {
            Arrays.fill(plainBytes, 0.toByte())
            result.error("value_too_large", "Secret exceeds maximum byte length", null)
            return
        }
        try {
            val secretKey = getOrCreateSecureKey()
            val cipher = Cipher.getInstance(SECURE_CIPHER)
            cipher.init(Cipher.ENCRYPT_MODE, secretKey)
            cipher.updateAAD(key.toByteArray(Charsets.UTF_8))
            val iv = cipher.iv
            val ciphertext = cipher.doFinal(plainBytes)
            val blob = ByteArray(2 + iv.size + ciphertext.size)
            blob[0] = SECURE_BLOB_VERSION
            blob[1] = iv.size.toByte()
            System.arraycopy(iv, 0, blob, 2, iv.size)
            System.arraycopy(ciphertext, 0, blob, 2 + iv.size, ciphertext.size)
            val encoded = Base64.encodeToString(blob, Base64.NO_WRAP)
            val prefs = getSharedPreferences(PREFS_SECURE, Context.MODE_PRIVATE)
            val committed = prefs.edit().putString(key, encoded).commit()
            if (!committed) {
                result.error("platform_error", "Could not persist encrypted secret", null)
            } else {
                result.success(null)
            }
        } catch (_: SecurityException) {
            result.error("access_denied", "Keystore access denied", null)
        } catch (_: Exception) {
            result.error("platform_error", "Failed to store secret", null)
        } finally {
            Arrays.fill(plainBytes, 0.toByte())
        }
    }

    private fun handleSecureRead(key: String?, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.error("unsupported", "Android Keystore AES-GCM requires API 23+", null)
            return
        }
        if (key == null || !VALID_SECURE_KEY_REGEX.matches(key)) {
            result.error("invalid_key", "Invalid secure storage key", null)
            return
        }
        val prefs = getSharedPreferences(PREFS_SECURE, Context.MODE_PRIVATE)
        val encoded = prefs.getString(key, null)
        if (encoded == null) {
            result.success(null)
            return
        }
        var plainBytes: ByteArray? = null
        try {
            val blob = Base64.decode(encoded, Base64.NO_WRAP)
            if (blob.size < 3 || blob[0] != SECURE_BLOB_VERSION) {
                prefs.edit().remove(key).commit()
                result.error("corrupted", "Unsupported encrypted blob format", null)
                return
            }
            val ivLen = blob[1].toInt() and 0xFF
            if (ivLen <= 0 || blob.size < 2 + ivLen + 16) {
                prefs.edit().remove(key).commit()
                result.error("corrupted", "Truncated encrypted blob", null)
                return
            }
            val iv = blob.copyOfRange(2, 2 + ivLen)
            val ciphertext = blob.copyOfRange(2 + ivLen, blob.size)
            val secretKey = getExistingSecureKey()
            if (secretKey == null) {
                prefs.edit().remove(key).commit()
                result.error("corrupted", "Keystore key missing", null)
                return
            }
            val cipher = Cipher.getInstance(SECURE_CIPHER)
            cipher.init(Cipher.DECRYPT_MODE, secretKey, GCMParameterSpec(SECURE_GCM_TAG_BITS, iv))
            cipher.updateAAD(key.toByteArray(Charsets.UTF_8))
            plainBytes = cipher.doFinal(ciphertext)
            result.success(String(plainBytes, Charsets.UTF_8))
        } catch (_: AEADBadTagException) {
            prefs.edit().remove(key).commit()
            result.error("corrupted", "Secret authentication failed", null)
        } catch (_: KeyPermanentlyInvalidatedException) {
            prefs.edit().remove(key).commit()
            result.error("corrupted", "Keystore key invalidated", null)
        } catch (_: IllegalArgumentException) {
            prefs.edit().remove(key).commit()
            result.error("corrupted", "Malformed encrypted blob", null)
        } catch (_: SecurityException) {
            result.error("access_denied", "Keystore access denied", null)
        } catch (_: Exception) {
            result.error("platform_error", "Failed to read secret", null)
        } finally {
            plainBytes?.let { Arrays.fill(it, 0.toByte()) }
        }
    }

    private fun handleSecureContainsKey(key: String?, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.error("unsupported", "Android Keystore AES-GCM requires API 23+", null)
            return
        }
        if (key == null || !VALID_SECURE_KEY_REGEX.matches(key)) {
            result.error("invalid_key", "Invalid secure storage key", null)
            return
        }
        val prefs = getSharedPreferences(PREFS_SECURE, Context.MODE_PRIVATE)
        result.success(prefs.contains(key))
    }

    private fun handleSecureDelete(key: String?, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.error("unsupported", "Android Keystore AES-GCM requires API 23+", null)
            return
        }
        if (key == null || !VALID_SECURE_KEY_REGEX.matches(key)) {
            result.error("invalid_key", "Invalid secure storage key", null)
            return
        }
        val prefs = getSharedPreferences(PREFS_SECURE, Context.MODE_PRIVATE)
        val committed = prefs.edit().remove(key).commit()
        if (!committed) {
            result.error("platform_error", "Could not delete secret", null)
        } else {
            result.success(null)
        }
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.M)
    private fun getExistingSecureKey(): SecretKey? {
        val keyStore = KeyStore.getInstance(KEYSTORE_PROVIDER)
        keyStore.load(null)
        return keyStore.getKey(SECURE_KEY_ALIAS, null) as? SecretKey
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.M)
    private fun getOrCreateSecureKey(): SecretKey {
        getExistingSecureKey()?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE_PROVIDER)
        val spec = KeyGenParameterSpec.Builder(
            SECURE_KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }
}
