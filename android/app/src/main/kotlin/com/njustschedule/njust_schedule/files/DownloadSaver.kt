package com.njustschedule.njust_schedule.files

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import androidx.annotation.RequiresApi
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import kotlin.concurrent.thread

/** Puts downloaded files where the user can find them and opens them. */
class DownloadSaver(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.junjie.jjyylesson/files"
        private const val FOLDER = "JJYY课表"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "saveToDownloads" -> {
                val path = call.argument<String>("path")
                val fileName = call.argument<String>("fileName")
                if (path.isNullOrBlank() || fileName.isNullOrBlank()) {
                    result.error("INVALID_ARGS", "Missing path or fileName", null)
                    return
                }
                // Large files take a while to copy.
                thread {
                    val saved = runCatching { save(File(path), fileName) }
                    activity.runOnUiThread {
                        saved.fold(
                            { result.success(it) },
                            { result.error("SAVE_FAILED", it.message, null) },
                        )
                    }
                }
            }

            "openFile" -> {
                val uri = call.argument<String>("uri")
                val mimeType = call.argument<String>("mimeType")
                if (uri.isNullOrBlank() || mimeType.isNullOrBlank()) {
                    result.error("INVALID_ARGS", "Missing uri or mimeType", null)
                    return
                }
                result.success(open(Uri.parse(uri), mimeType))
            }

            else -> result.notImplemented()
        }
    }

    private fun save(source: File, fileName: String): Map<String, String> {
        val mimeType = MimeTypeMap.getSingleton()
            .getMimeTypeFromExtension(fileName.substringAfterLast('.', "").lowercase(Locale.ROOT))
            ?: "application/octet-stream"
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveToMediaStore(source, fileName, mimeType)
        } else {
            saveToAppFolder(source, fileName, mimeType)
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun saveToMediaStore(
        source: File,
        fileName: String,
        mimeType: String,
    ): Map<String, String> {
        val resolver = activity.applicationContext.contentResolver
        val folder = "${Environment.DIRECTORY_DOWNLOADS}/$FOLDER"
        val uri = resolver.insert(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, folder)
                put(MediaStore.Downloads.IS_PENDING, 1)
            },
        ) ?: throw IllegalStateException("Cannot create the download entry")
        try {
            resolver.openOutputStream(uri)?.use { output ->
                source.inputStream().use { it.copyTo(output) }
            } ?: throw IllegalStateException("Cannot write the download")
            resolver.update(
                uri,
                ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) },
                null,
                null,
            )
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        // The system renames duplicates, for example to "a (1).pdf".
        val savedName = resolver.query(
            uri,
            arrayOf(MediaStore.Downloads.DISPLAY_NAME),
            null,
            null,
            null,
        )?.use { if (it.moveToFirst()) it.getString(0) else null } ?: fileName
        return mapOf(
            "uri" to uri.toString(),
            "mimeType" to mimeType,
            "location" to "$folder/$savedName",
        )
    }

    /** Before Android 10 the shared folder needs a storage permission. */
    private fun saveToAppFolder(
        source: File,
        fileName: String,
        mimeType: String,
    ): Map<String, String> {
        val context: Context = activity.applicationContext
        val folder = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?: throw IllegalStateException("Shared storage is unavailable")
        val stem = fileName.substringBeforeLast('.')
        val extension = fileName.removePrefix(stem)
        val target = generateSequence(0) { it + 1 }
            .map { File(folder, if (it == 0) fileName else "$stem ($it)$extension") }
            .first { !it.exists() }
        try {
            source.copyTo(target)
        } catch (e: Exception) {
            target.delete()
            throw e
        }
        val uri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            target,
        )
        return mapOf(
            "uri" to uri.toString(),
            "mimeType" to mimeType,
            "location" to target.absolutePath,
        )
    }

    private fun open(uri: Uri, mimeType: String): Boolean = try {
        activity.startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, mimeType)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
        true
    } catch (_: ActivityNotFoundException) {
        false
    }
}
