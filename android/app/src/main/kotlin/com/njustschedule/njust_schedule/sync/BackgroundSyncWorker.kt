package com.njustschedule.njust_schedule.sync

import com.njustschedule.njust_schedule.R
import com.njustschedule.njust_schedule.widget.AppLocale
import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.njustschedule.njust_schedule.security.CredentialVault
import com.njustschedule.njust_schedule.widget.ScheduleReminderReceiver
import com.njustschedule.njust_schedule.widget.WidgetSnapshotStore
import com.njustschedule.njust_schedule.widget.WidgetUpdater
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class BackgroundSyncWorker(
    appContext: Context,
    params: WorkerParameters,
) : Worker(appContext, params) {

    override fun doWork(): Result {
        // Periodic and one-time work are separate unique chains and may overlap;
        // only one headless engine may log in and write storage at a time.
        if (!running.compareAndSet(false, true)) {
            return if (runAttemptCount < 2) Result.retry() else Result.failure()
        }
        return try {
            runEngineSync()
        } finally {
            running.set(false)
        }
    }

    /** Waits for Dart to call `finish`, bailing out early if WorkManager stops us. */
    private fun awaitFinishOrStopped(latch: CountDownLatch): Boolean {
        repeat(FINISH_TIMEOUT_SECONDS) {
            try {
                if (latch.await(1, TimeUnit.SECONDS)) return true
            } catch (_: InterruptedException) {
                return false
            }
            if (isStopped) return false
        }
        return false
    }

    private fun runEngineSync(): Result {
        val ctx = applicationContext
        val mainHandler = Handler(Looper.getMainLooper())
        val latch = CountDownLatch(1)
        val successFlag = AtomicBoolean(true)
        var engineRef: FlutterEngine? = null

        mainHandler.post {
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                if (!loader.initialized()) {
                    loader.startInitialization(ctx)
                    loader.ensureInitializationComplete(ctx, null)
                }
                val engine = FlutterEngine(ctx)
                engineRef = engine

                MethodChannel(engine.dartExecutor.binaryMessenger, BG_CHANNEL)
                    .setMethodCallHandler { call, result ->
                        when (call.method) {
                            "readCredentials" -> {
                                result.success(
                                    mapOf(
                                        "studentId" to (CredentialVault.readSecret(ctx, "ids_student_id") ?: ""),
                                        "password" to (CredentialVault.readSecret(ctx, "ids_password") ?: ""),
                                    ),
                                )
                            }

                            "readCookies" -> {
                                result.success(CredentialVault.readSecret(ctx, "session_cookies_v1") ?: "")
                            }

                            "saveCookies" -> {
                                val raw = call.argument<String>("value") ?: ""
                                if (raw.isEmpty()) {
                                    CredentialVault.deleteSecret(ctx, "session_cookies_v1")
                                    result.success(true)
                                } else {
                                    result.success(CredentialVault.saveSecret(ctx, "session_cookies_v1", raw))
                                }
                            }

                            "notifyUpdate" -> {
                                val category = call.argument<String>("category") ?: "diff"
                                val title = call.argument<String>("title") ?: AppLocale.localized(ctx).getString(R.string.bg_update_title)
                                val body = call.argument<String>("body") ?: ""
                                val route = call.argument<String>("route") ?: "/schedule"
                                val sent = ScheduleReminderReceiver.postBackgroundAlert(
                                    context = ctx,
                                    category = category,
                                    title = title,
                                    body = body,
                                    route = route,
                                )
                                result.success(sent)
                            }

                            "refreshWidgets" -> {
                                val payloadJson = call.argument<String>("payloadJson")
                                if (!payloadJson.isNullOrBlank()) {
                                    WidgetSnapshotStore.savePayloadJson(ctx, payloadJson)
                                }
                                WidgetUpdater.refreshAll(ctx)
                                ScheduleReminderReceiver.scheduleNextReminder(ctx)
                                result.success(true)
                            }

                            "finish" -> {
                                val ok = call.argument<Boolean>("success") ?: true
                                val summary = call.argument<String>("summary") ?: AppLocale.localized(ctx).getString(R.string.bg_done)
                                successFlag.set(ok)
                                recordRunStatus(ctx, if (ok) "ok" else "warn", summary)
                                result.success(true)
                                latch.countDown()
                            }

                            else -> result.notImplemented()
                        }
                    }

                val entrypoint = DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "backgroundSyncEntrypoint",
                )
                engine.dartExecutor.executeDartEntrypoint(entrypoint)
            } catch (t: Throwable) {
                recordRunStatus(ctx, "error", t.message ?: AppLocale.localized(ctx).getString(R.string.bg_engine_failed))
                successFlag.set(false)
                latch.countDown()
            }
        }

        val completed = awaitFinishOrStopped(latch)
        if (!completed && !isStopped) {
            recordRunStatus(ctx, "timeout", AppLocale.localized(ctx).getString(R.string.bg_timeout))
        }

        val destroyLatch = CountDownLatch(1)
        mainHandler.post {
            try {
                engineRef?.destroy()
            } catch (_: Throwable) {
            } finally {
                destroyLatch.countDown()
            }
        }
        try {
            destroyLatch.await(3, TimeUnit.SECONDS)
        } catch (_: InterruptedException) {
        }

        return when {
            !completed -> if (isStopped && runAttemptCount < 3) Result.retry() else Result.failure()
            successFlag.get() -> Result.success()
            else -> Result.failure()
        }
    }

    companion object {
        const val BG_CHANNEL = "com.junjie.jjyylesson/background_sync"
        private const val UNIQUE_PERIODIC_WORK = "jjyy_periodic_academic_sync"
        private const val UNIQUE_ONE_TIME_WORK = "jjyy_immediate_academic_sync"
        private const val PREFS_NAME = "jjyy_bg_sync_meta"
        private const val KEY_ENABLED = "enabled"
        private const val KEY_INTERVAL_HOURS = "interval_hours"
        private const val KEY_LAST_TIME = "last_time"
        private const val KEY_LAST_STATUS = "last_status"
        private const val KEY_LAST_SUMMARY = "last_summary"
        private const val FINISH_TIMEOUT_SECONDS = 120

        /** Process-wide guard so periodic and one-time runs never execute concurrently. */
        private val running = AtomicBoolean(false)

        fun configurePeriodic(context: Context, enabled: Boolean, intervalHours: Int) {
            val clampedHours = intervalHours.coerceIn(1, 24)
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ENABLED, enabled)
                .putInt(KEY_INTERVAL_HOURS, clampedHours)
                .apply()

            val wm = WorkManager.getInstance(context)
            if (!enabled) {
                wm.cancelUniqueWork(UNIQUE_PERIODIC_WORK)
                return
            }
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val request = PeriodicWorkRequestBuilder<BackgroundSyncWorker>(
                clampedHours.toLong(),
                TimeUnit.HOURS,
            )
                .setConstraints(constraints)
                .build()
            wm.enqueueUniquePeriodicWork(
                UNIQUE_PERIODIC_WORK,
                ExistingPeriodicWorkPolicy.UPDATE,
                request,
            )
        }

        fun runOnceNow(context: Context) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val request = OneTimeWorkRequestBuilder<BackgroundSyncWorker>()
                .setConstraints(constraints)
                .build()
            WorkManager.getInstance(context).enqueueUniqueWork(
                UNIQUE_ONE_TIME_WORK,
                ExistingWorkPolicy.KEEP,
                request,
            )
        }

        fun recordRunStatus(context: Context, status: String, summary: String) {
            val nowIso = SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.CHINA).format(Date())
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_LAST_TIME, nowIso)
                .putString(KEY_LAST_STATUS, status)
                .putString(KEY_LAST_SUMMARY, summary)
                .apply()
        }

        fun getStatusMap(context: Context): Map<String, Any> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return mapOf(
                "enabled" to prefs.getBoolean(KEY_ENABLED, false),
                "intervalHours" to prefs.getInt(KEY_INTERVAL_HOURS, 6),
                "lastTime" to (prefs.getString(KEY_LAST_TIME, "") ?: ""),
                "lastStatus" to (prefs.getString(KEY_LAST_STATUS, "idle") ?: "idle"),
                "lastSummary" to (prefs.getString(KEY_LAST_SUMMARY, "") ?: ""),
                "hasCredentials" to CredentialVault.hasSecret(context, "ids_password"),
            )
        }
    }
}
