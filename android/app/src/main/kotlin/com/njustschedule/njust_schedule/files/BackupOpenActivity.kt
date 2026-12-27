package com.njustschedule.njust_schedule.files

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import com.njustschedule.njust_schedule.MainActivity
import com.njustschedule.njust_schedule.widget.WidgetUpdater
import java.io.File
import kotlin.concurrent.thread

/**
 * Receives a `.jjyybackup` file opened in WeChat or a file manager, copies it and
 * hands over to the app, which asks before restoring. A separate activity, so the
 * app itself never runs a second time inside the other app's task.
 */
class BackupOpenActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val uri = intent?.data
        // Nobody else may make the app read its own private files.
        // Android accepts a user in front: "0@com.example".
        val isOwn = uri?.authority?.substringAfterLast('@')?.startsWith(packageName) == true
        if (intent?.action != Intent.ACTION_VIEW || isOwn) {
            finish()
            return
        }
        thread {
            // The permission to read the file ends with this activity.
            val copy = save(applicationContext, uri)
            runOnUiThread {
                if (isFinishing || isDestroyed) {
                    copy?.delete()
                    return@runOnUiThread
                }
                // Only a complete file ever gets the name that the app reads.
                val target = file(applicationContext)
                if (copy?.renameTo(target) != true) {
                    copy?.delete()
                    target.delete()
                }
                startActivity(
                    Intent(this, MainActivity::class.java).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP
                        putExtra(WidgetUpdater.EXTRA_LAUNCH_ROUTE, ROUTE)
                    },
                )
                finish()
            }
        }
    }

    companion object {
        private const val ROUTE = "backup_file"
        private const val MAX_BYTES = 20 * 1024 * 1024

        private fun file(context: Context) = File(context.cacheDir, "incoming.jjyybackup")

        /** A copy of the file, or null: then the app says that it could not be opened. */
        private fun save(context: Context, uri: Uri?): File? {
            if (uri == null || uri.scheme != "content") return null
            var part: File? = null
            try {
                val copy = File.createTempFile("incoming", null, context.cacheDir)
                part = copy
                val input = context.contentResolver.openInputStream(uri)
                    ?: throw IllegalStateException("No content")
                input.use {
                    copy.outputStream().use { output ->
                        val buffer = ByteArray(64 * 1024)
                        var total = 0
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            total += count
                            if (total > MAX_BYTES) throw IllegalStateException("Backup too large")
                            output.write(buffer, 0, count)
                        }
                    }
                }
                return copy
            } catch (_: Exception) {
                part?.delete()
                return null
            }
        }

        /** The file opened last, once; null when it could not be read. */
        fun take(context: Context): ByteArray? {
            val source = file(context)
            return try {
                if (source.exists()) source.readBytes() else null
            } catch (_: Exception) {
                null
            } finally {
                source.delete()
            }
        }
    }
}
