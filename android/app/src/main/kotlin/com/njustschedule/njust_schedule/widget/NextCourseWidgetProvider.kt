package com.njustschedule.njust_schedule.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import com.njustschedule.njust_schedule.R
import java.util.Calendar
import kotlin.math.max

class NextCourseWidgetProvider : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        WidgetUpdater.refreshAll(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == WidgetUpdater.ACTION_WIDGET_PINNED) {
            WidgetUpdater.refreshAll(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        updateWidgets(context, appWidgetManager, appWidgetIds)
    }

    companion object {
        private data class MiniEvent(
            val isExam: Boolean,
            val title: String,
            val timeRange: String,
            val location: String,
            val startEpochMs: Long,
            val endEpochMs: Long,
            val startTimeText: String,
        )

        fun updateWidgets(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray,
        ) {
            for (appWidgetId in appWidgetIds) {
                val views = try {
                    buildRemoteViews(AppLocale.localized(context))
                } catch (_: Throwable) {
                    buildFallbackViews(AppLocale.localized(context))
                }
                try {
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                } catch (_: Throwable) {
                }
            }
        }

        private fun buildFallbackViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_next_course)
            views.setTextViewText(R.id.tv_next_badge, context.getString(R.string.app_name))
            views.setTextViewText(R.id.tv_next_title, context.getString(R.string.w_tap_to_sync))
            views.setTextViewText(R.id.tv_next_meta, context.getString(R.string.w_login_hint))
            views.setTextViewText(R.id.tv_next_countdown, "")
            views.setOnClickPendingIntent(
                R.id.widget_next_root,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_day", 1201),
            )
            return views
        }

        private fun buildRemoteViews(context: Context): RemoteViews {
            val payload = WidgetSnapshotStore.loadPayload(context)
            val isDark = WidgetSnapshotStore.isDarkTheme(context, payload)
            val views = RemoteViews(context.packageName, R.layout.widget_next_course)

            val primaryText = if (isDark) 0xFFF1F5F9.toInt() else 0xFF0F172A.toInt()
            val secondaryText = if (isDark) 0xFF94A3B8.toInt() else 0xFF475569.toInt()
            val examAccent = if (isDark) 0xFFFCA5A5.toInt() else 0xFFDC2626.toInt()
            val accentColor = if (payload?.followTheme == true) {
                TodayListWidgetProvider.blendAccentForTheme(payload.seedColorArgb, isDark)
            } else {
                if (isDark) 0xFF93C5FD.toInt() else 0xFF1D4ED8.toInt()
            }

            fun applyEventStyle(isExam: Boolean) {
                val tint = if (isExam) examAccent else accentColor
                val pillRes = if (isExam) {
                    if (isDark) R.drawable.widget_exam_pill_dark else R.drawable.widget_exam_pill_light
                } else {
                    if (isDark) R.drawable.widget_pill_dark else R.drawable.widget_pill_light
                }
                views.setInt(R.id.tv_next_badge, "setBackgroundResource", pillRes)
                views.setTextColor(R.id.tv_next_badge, tint)
                views.setTextColor(R.id.tv_next_countdown, tint)
                views.setTextColor(R.id.chrono_next_countdown, tint)
                views.setOnClickPendingIntent(
                    R.id.widget_next_root,
                    WidgetUpdater.buildLaunchAppIntent(
                        context,
                        if (isExam) "exams" else "schedule_day",
                        if (isExam) 1202 else 1201,
                    ),
                )
            }

            views.setInt(
                R.id.widget_next_root,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_card_dark else R.drawable.widget_card_light,
            )
            views.setTextColor(R.id.tv_next_title, primaryText)
            views.setTextColor(R.id.tv_next_meta, secondaryText)
            views.setViewVisibility(R.id.tv_next_countdown, View.VISIBLE)
            views.setViewVisibility(R.id.chrono_next_countdown, View.GONE)
            views.setChronometer(R.id.chrono_next_countdown, SystemClock.elapsedRealtime(), null, false)
            applyEventStyle(isExam = false)

            if (payload == null) {
                views.setTextViewText(R.id.tv_next_badge, context.getString(R.string.app_name))
                views.setTextViewText(R.id.tv_next_title, context.getString(R.string.w_tap_to_sync))
                views.setTextViewText(R.id.tv_next_meta, context.getString(R.string.w_login_hint))
                views.setTextViewText(R.id.tv_next_countdown, "")
                return views
            }

            val nowCal = WidgetSnapshotStore.beijingCalendarNow()
            val nowMs = nowCal.timeInMillis
            val todayMidnight = (nowCal.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val todayCourses = WidgetSnapshotStore.coursesForDate(payload, todayMidnight)
            val todayExams = WidgetSnapshotStore.examsForDate(payload, todayMidnight)

            val todayEvents = (
                todayCourses.map { occ ->
                    MiniEvent(
                        isExam = false,
                        title = occ.course.name,
                        timeRange = "${occ.startTimeText}-${occ.endTimeText}",
                        location = occ.course.classroom.ifBlank { context.getString(R.string.room_tbd) },
                        startEpochMs = occ.startEpochMs,
                        endEpochMs = occ.endEpochMs,
                        startTimeText = occ.startTimeText,
                    )
                } + todayExams.map { occ ->
                    val range = if (occ.endTimeText.isNotBlank()) {
                        "${occ.startTimeText}-${occ.endTimeText}"
                    } else {
                        occ.exam.timeText.ifBlank { occ.startTimeText }
                    }
                    MiniEvent(
                        isExam = true,
                        title = occ.exam.courseName,
                        timeRange = range,
                        location = WidgetSnapshotStore.formatExamLocation(context, occ.exam.room, occ.exam.seat),
                        startEpochMs = occ.startEpochMs,
                        endEpochMs = occ.endEpochMs,
                        startTimeText = occ.startTimeText,
                    )
                }
                ).sortedWith(
                compareBy<MiniEvent>(
                    { it.startEpochMs },
                    { if (it.isExam) 0 else 1 },
                    { it.endEpochMs },
                ),
            )

            val ongoing = todayEvents
                .filter { it.startEpochMs <= nowMs && it.endEpochMs > nowMs }
                .minWithOrNull(compareBy<MiniEvent>({ if (it.isExam) 0 else 1 }, { it.endEpochMs }))
            val nextToday = todayEvents.firstOrNull { it.startEpochMs > nowMs }

            if (ongoing != null) {
                applyEventStyle(isExam = ongoing.isExam)
                views.setTextViewText(
                    R.id.tv_next_badge,
                    if (ongoing.isExam) context.getString(R.string.w_in_exam) else context.getString(R.string.w_in_class),
                )
                views.setTextViewText(R.id.tv_next_title, ongoing.title)
                views.setTextViewText(R.id.tv_next_meta, "${ongoing.timeRange}\n${ongoing.location}")
                if (!showLiveCountdown(
                        context,
                        views,
                        remainMs = ongoing.endEpochMs - nowMs,
                        format = context.getString(if (ongoing.isExam) R.string.w_exam_remain_live else R.string.w_class_remain_live),
                    )
                ) {
                    val remainMin = max(1L, (ongoing.endEpochMs - nowMs) / 60_000L)
                    views.setTextViewText(
                        R.id.tv_next_countdown,
                        if (ongoing.isExam) context.getString(R.string.w_exam_remain, remainMin) else context.getString(R.string.w_class_remain, remainMin),
                    )
                }
            } else if (nextToday != null) {
                applyEventStyle(isExam = nextToday.isExam)
                views.setTextViewText(
                    R.id.tv_next_badge,
                    if (nextToday.isExam) context.getString(R.string.w_next_exam) else context.getString(R.string.w_next_class),
                )
                views.setTextViewText(R.id.tv_next_title, nextToday.title)
                views.setTextViewText(R.id.tv_next_meta, "${nextToday.timeRange}\n${nextToday.location}")
                if (!showLiveCountdown(
                        context,
                        views,
                        remainMs = nextToday.startEpochMs - nowMs,
                        format = context.getString(if (nextToday.isExam) R.string.w_exam_starts_live else R.string.w_class_starts_live),
                    )
                ) {
                    val waitMin = max(1L, (nextToday.startEpochMs - nowMs) / 60_000L)
                    val waitText = formatWaitMinutes(context, waitMin)
                    views.setTextViewText(
                        R.id.tv_next_countdown,
                        if (nextToday.isExam) context.getString(R.string.w_exam_starts_in, waitText) else context.getString(R.string.w_class_starts_in, waitText),
                    )
                }
            } else {
                val tomorrowMidnight = (todayMidnight.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_MONTH, 1)
                }
                val tomorrowFirstCourse = WidgetSnapshotStore.coursesForDate(payload, tomorrowMidnight).firstOrNull()
                val tomorrowFirstExam = WidgetSnapshotStore.examsForDate(payload, tomorrowMidnight).firstOrNull()
                val pickTomorrowExam = when {
                    tomorrowFirstExam == null -> false
                    tomorrowFirstCourse == null -> true
                    else -> tomorrowFirstExam.startEpochMs <= tomorrowFirstCourse.startEpochMs
                }

                if (pickTomorrowExam && tomorrowFirstExam != null) {
                    applyEventStyle(isExam = true)
                    views.setTextViewText(R.id.tv_next_badge, context.getString(R.string.w_tomorrow_exam_badge))
                    views.setTextViewText(R.id.tv_next_title, tomorrowFirstExam.exam.courseName)
                    val loc = WidgetSnapshotStore.formatExamLocation(context, 
                        tomorrowFirstExam.exam.room,
                        tomorrowFirstExam.exam.seat,
                    )
                    views.setTextViewText(
                        R.id.tv_next_meta,
                        context.getString(R.string.w_tomorrow_at, tomorrowFirstExam.startTimeText) + "\n$loc",
                    )
                    views.setTextViewText(R.id.tv_next_countdown, context.getString(R.string.w_tomorrow_first_exam))
                } else if (tomorrowFirstCourse != null) {
                    applyEventStyle(isExam = false)
                    views.setTextViewText(
                        R.id.tv_next_badge,
                        endedBadgeText(context, todayCourses.size, todayExams.size),
                    )
                    views.setTextViewText(R.id.tv_next_title, tomorrowFirstCourse.course.name)
                    val room = tomorrowFirstCourse.course.classroom.ifBlank { context.getString(R.string.room_tbd) }
                    views.setTextViewText(
                        R.id.tv_next_meta,
                        context.getString(R.string.w_tomorrow_at, tomorrowFirstCourse.startTimeText) + "\n$room",
                    )
                    views.setTextViewText(R.id.tv_next_countdown, context.getString(R.string.w_tomorrow_first_class))
                } else {
                    val nearestExam = payload.exams
                        .filter { exam ->
                            val endMs = WidgetSnapshotStore.effectiveExamEndEpochMs(exam)
                            endMs == null || endMs > nowMs
                        }
                        .minByOrNull { it.startEpochMs ?: Long.MAX_VALUE }
                    if (nearestExam != null) {
                        applyEventStyle(isExam = true)
                        views.setTextViewText(R.id.tv_next_badge, context.getString(R.string.w_upcoming_exam))
                        views.setTextViewText(R.id.tv_next_title, nearestExam.courseName)
                        val whenText = WidgetSnapshotStore.examWhenText(context, nearestExam, todayMidnight, nowMs)
                        val loc = WidgetSnapshotStore.formatExamLocation(context, nearestExam.room, nearestExam.seat)
                        views.setTextViewText(R.id.tv_next_meta, "$whenText\n$loc")
                        val countdown = nearestExam.startEpochMs?.let { startMs ->
                            val dayDiff = WidgetSnapshotStore.examDayDiff(startMs, todayMidnight)
                            if (dayDiff > 0) context.getString(R.string.w_exam_in_days, dayDiff) else null
                        } ?: context.getString(R.string.w_exam_time_tbd)
                        views.setTextViewText(R.id.tv_next_countdown, countdown)
                    } else {
                        applyEventStyle(isExam = false)
                        views.setTextViewText(
                            R.id.tv_next_badge,
                            endedBadgeText(context, todayCourses.size, todayExams.size),
                        )
                        views.setTextViewText(R.id.tv_next_title, context.getString(R.string.w_rest))
                        views.setTextViewText(R.id.tv_next_meta, context.getString(R.string.w_nothing_two_days))
                        views.setTextViewText(R.id.tv_next_countdown, context.getString(R.string.w_tap_week))
                    }
                }
            }
            return views
        }

        /**
         * Shows a countdown the launcher runs by itself. Without exact alarms the
         * widget may be refreshed late and the countdown would go below zero, so
         * this returns false and the caller shows plain text instead.
         */
        private fun showLiveCountdown(
            context: Context,
            views: RemoteViews,
            remainMs: Long,
            format: String,
        ): Boolean {
            if (!WidgetUpdater.canTickExactly(context)) return false
            views.setViewVisibility(R.id.tv_next_countdown, View.GONE)
            views.setViewVisibility(R.id.chrono_next_countdown, View.VISIBLE)
            views.setChronometerCountDown(R.id.chrono_next_countdown, true)
            views.setChronometer(
                R.id.chrono_next_countdown,
                SystemClock.elapsedRealtime() + remainMs,
                format,
                true,
            )
            return true
        }

        private fun endedBadgeText(context: Context, courseCount: Int, examCount: Int): String = when {
            courseCount > 0 && examCount > 0 -> context.getString(R.string.w_day_ended)
            examCount > 0 -> context.getString(R.string.w_exams_done)
            courseCount > 0 -> context.getString(R.string.w_classes_done)
            else -> context.getString(R.string.w_no_plan_today)
        }

        private fun formatWaitMinutes(context: Context, waitMin: Long): String {
            if (waitMin < 60) return context.getString(R.string.wait_min, waitMin)
            val h = waitMin / 60
            val m = waitMin % 60
            return if (m > 0) context.getString(R.string.wait_h_min, h, m) else context.getString(R.string.wait_h, h)
        }
    }
}
