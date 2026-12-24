package com.njustschedule.njust_schedule.widget

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationCompat
import com.njustschedule.njust_schedule.R
import java.util.Calendar
import kotlin.math.max

/**
 * Renders ongoing class progress notifications:
 * - On Android 16 (API 36+), uses native Notification.ProgressStyle and a countdown chip
 *   with promoted ongoing request (`android.requestPromotedOngoing`) for Live Updates.
 * - On Android 7-15, falls back cleanly to a silent ongoing NotificationCompat progress bar.
 */
object LiveCourseNotificationManager {
    private const val CHANNEL_LIVE_COURSE = "jjyy_live_course"
    private const val NOTIF_ID = 9201

    fun updateFromSnapshot(context: Context, payload: SnapshotPayload?) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        if (payload == null ||
            !payload.liveCourseNotificationEnabled ||
            !ScheduleReminderReceiver.canPostNotifications(context)
        ) {
            nm.cancel(NOTIF_ID)
            return
        }

        val nowCal = WidgetSnapshotStore.beijingCalendarNow()
        val nowMs = nowCal.timeInMillis
        val todayMidnight = (nowCal.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val todayList = WidgetSnapshotStore.coursesForDate(payload, todayMidnight)
        val ongoing = todayList.firstOrNull { occ ->
            occ.startEpochMs <= nowMs && nowMs < occ.endEpochMs
        }
        if (ongoing == null) {
            nm.cancel(NOTIF_ID)
            return
        }

        val duration = max(1L, ongoing.endEpochMs - ongoing.startEpochMs)
        val elapsed = (nowMs - ongoing.startEpochMs).coerceIn(0L, duration)
        val progress = ((elapsed * 100.0) / duration).toInt().coerceIn(0, 100)
        val lc = AppLocale.localized(context)
        val roomPart = ongoing.course.classroom.ifBlank { lc.getString(R.string.room_tbd) }

        postProgressNotification(
            context = context,
            nm = nm,
            title = lc.getString(R.string.live_title, ongoing.course.name),
            body = lc.getString(
                R.string.live_body,
                roomPart,
                ongoing.startTimeText,
                ongoing.endTimeText,
            ),
            endEpochMs = ongoing.endEpochMs,
            progress = progress,
        )
    }

    fun sendPreview(context: Context): Boolean {
        if (!ScheduleReminderReceiver.canPostNotifications(context)) return false
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return false
        return try {
            val lc = AppLocale.localized(context)
            postProgressNotification(
                context = context,
                nm = nm,
                title = lc.getString(R.string.live_title, lc.getString(R.string.live_preview_course)),
                body = lc.getString(
                    R.string.live_body,
                    lc.getString(R.string.live_preview_room),
                    "08:00",
                    "09:35",
                ),
                endEpochMs = System.currentTimeMillis() + 28 * 60_000L,
                progress = 68,
            )
            true
        } catch (_: Throwable) {
            false
        }
    }

    /** Creates the channel, or renames an existing one to the current app language. */
    fun ensureChannel(context: Context, nm: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val lc = AppLocale.localized(context)
        nm.createNotificationChannel(
            NotificationChannel(
                CHANNEL_LIVE_COURSE,
                lc.getString(R.string.ch_live_name),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = lc.getString(R.string.ch_live_desc)
                setShowBadge(false)
            },
        )
    }

    private fun postProgressNotification(
        context: Context,
        nm: NotificationManager,
        title: String,
        body: String,
        endEpochMs: Long,
        progress: Int,
    ) {
        ensureChannel(context, nm)
        // The system counts down by itself and removes the notification at the end.
        val remainMs = max(1L, endEpochMs - System.currentTimeMillis())
        val launchIntent = WidgetUpdater.buildLaunchAppIntent(
            context = context,
            route = "schedule_day",
            requestCode = NOTIF_ID,
        )

        if (Build.VERSION.SDK_INT >= 36) {
            try {
                val style = Notification.ProgressStyle()
                    .setProgress(progress)
                val extras = Bundle().apply {
                    putBoolean("android.requestPromotedOngoing", true)
                }
                val builder = Notification.Builder(context, CHANNEL_LIVE_COURSE)
                    .setSmallIcon(R.drawable.ic_stat_schedule)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setWhen(endEpochMs)
                    .setShowWhen(true)
                    .setUsesChronometer(true)
                    .setChronometerCountDown(true)
                    .setTimeoutAfter(remainMs)
                    .setStyle(style)
                    .setOngoing(true)
                    .setOnlyAlertOnce(true)
                    .setContentIntent(launchIntent)
                    .addExtras(extras)
                nm.notify(NOTIF_ID, builder.build())
                return
            } catch (_: Throwable) {
                // Fall back gracefully if ROM rejects promoted ProgressStyle.
            }
        }

        val compat = NotificationCompat.Builder(context, CHANNEL_LIVE_COURSE)
            .setSmallIcon(R.drawable.ic_stat_schedule)
            .setContentTitle(title)
            .setContentText(body)
            .setProgress(100, progress, false)
            .setWhen(endEpochMs)
            .setShowWhen(true)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setTimeoutAfter(remainMs)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setContentIntent(launchIntent)
            .build()
        nm.notify(NOTIF_ID, compat)
    }
}
