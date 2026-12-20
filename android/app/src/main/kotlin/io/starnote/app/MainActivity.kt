package io.starnote.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    companion object {
        private const val REQ_CODE_LOCATION = 1042
        private const val REQ_CODE_EXPORT_DOCUMENT = 1043
        private const val REQ_CODE_PICK_IMAGE = 1044
        private const val REQ_CODE_PICK_SHARED_LIST = 1045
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
        private const val DEFAULT_TIMEOUT_MS = 15_000L
        private const val MIN_TIMEOUT_MS = 3_000L
        private const val MAX_TIMEOUT_MS = 30_000L
        private const val MAX_LAST_KNOWN_AGE_MS = 10L * 60L * 1000L
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var requestedWithRationale = false
    private var activeLocationCancel: (() -> Unit)? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportBytes: ByteArray? = null
    private var pendingExportFileName: String? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingSharedListResult: MethodChannel.Result? = null
    private var pendingSharedListMaxBytes: Long = MAX_SHARED_LIST_BYTES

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
        activeLocationCancel?.invoke()
        activeLocationCancel = null
        pendingPermissionResult = null
        requestedWithRationale = false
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
}
