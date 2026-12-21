package com.jbenjamin01.brisk

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "brisk/sounds")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "importSound" -> {
                        val path = call.argument<String>("path")
                        val name = call.argument<String>("name")
                        val alarm = call.argument<String>("kind") == "alarm"
                        if (path == null || name == null) {
                            result.error("args", "path and name are required", null)
                        } else {
                            try {
                                result.success(importSound(File(path), name, alarm))
                            } catch (e: Exception) {
                                result.error("import", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Copies [file] into Notifications/Brisk (or Alarms/Brisk when [alarm])
     * through MediaStore, so the
     * notification system (another process) can play it. Returns its
     * content:// address, or null before Android 10, where this would need
     * the storage permission.
     */
    private fun importSound(file: File, name: String, alarm: Boolean): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, name)
            val folder =
                if (alarm) Environment.DIRECTORY_ALARMS else Environment.DIRECTORY_NOTIFICATIONS
            put(MediaStore.Audio.Media.RELATIVE_PATH, "$folder/Brisk")
            put(
                if (alarm) MediaStore.Audio.Media.IS_ALARM else MediaStore.Audio.Media.IS_NOTIFICATION,
                1,
            )
            put(MediaStore.Audio.Media.IS_PENDING, 1)
        }
        val resolver = contentResolver
        val collection =
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val uri = resolver.insert(collection, values)
            ?: throw IllegalStateException("MediaStore refused the file")
        try {
            resolver.openOutputStream(uri).use { output ->
                requireNotNull(output) { "Cannot write $uri" }
                file.inputStream().use { input -> input.copyTo(output) }
            }
            values.clear()
            values.put(MediaStore.Audio.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        return uri.toString()
    }
}
