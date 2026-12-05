package com.njustschedule.njust_schedule.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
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
                    buildRemoteViews(context)
                } catch (_: Throwable) {
                    buildFallbackViews(context)
                }
                try {
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                } catch (_: Throwable) {
                }
            }
        }

        private fun buildFallbackViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_next_course)
            views.setTextViewText(R.id.tv_next_badge, "JJYY课表")
            views.setTextViewText(R.id.tv_next_title, "点击同步课表与考试")
            views.setTextViewText(R.id.tv_next_meta, "登录后自动显示下一节课程与考试")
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
            applyEventStyle(isExam = false)

            if (payload == null) {
                views.setTextViewText(R.id.tv_next_badge, "JJYY课表")
                views.setTextViewText(R.id.tv_next_title, "点击同步课表与考试")
                views.setTextViewText(R.id.tv_next_meta, "登录后自动显示下一节课程与考试")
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
                        location = occ.course.classroom.ifBlank { "教室待定" },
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
                        location = WidgetSnapshotStore.formatExamLocation(occ.exam.room, occ.exam.seat),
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
                val remainMin = max(1L, (ongoing.endEpochMs - nowMs) / 60_000L)
                applyEventStyle(isExam = ongoing.isExam)
                views.setTextViewText(
                    R.id.tv_next_badge,
                    if (ongoing.isExam) "考试中" else "上课中",
                )
                views.setTextViewText(R.id.tv_next_title, ongoing.title)
                views.setTextViewText(R.id.tv_next_meta, "${ongoing.timeRange}\n${ongoing.location}")
                views.setTextViewText(
                    R.id.tv_next_countdown,
                    if (ongoing.isExam) "距离交卷约 ${remainMin} 分钟" else "距离下课约 ${remainMin} 分钟",
                )
            } else if (nextToday != null) {
                val waitMin = max(1L, (nextToday.startEpochMs - nowMs) / 60_000L)
                val waitText = formatWaitMinutes(waitMin)
                applyEventStyle(isExam = nextToday.isExam)
                views.setTextViewText(
                    R.id.tv_next_badge,
                    if (nextToday.isExam) "下一场考试" else "下一节课",
                )
                views.setTextViewText(R.id.tv_next_title, nextToday.title)
                views.setTextViewText(R.id.tv_next_meta, "${nextToday.timeRange}\n${nextToday.location}")
                views.setTextViewText(
                    R.id.tv_next_countdown,
                    if (nextToday.isExam) "${waitText}后开考" else "${waitText}后上课",
                )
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
                    views.setTextViewText(R.id.tv_next_badge, "明日考试")
                    views.setTextViewText(R.id.tv_next_title, tomorrowFirstExam.exam.courseName)
                    val loc = WidgetSnapshotStore.formatExamLocation(
                        tomorrowFirstExam.exam.room,
                        tomorrowFirstExam.exam.seat,
                    )
                    views.setTextViewText(
                        R.id.tv_next_meta,
                        "明日 ${tomorrowFirstExam.startTimeText}\n$loc",
                    )
                    views.setTextViewText(R.id.tv_next_countdown, "明日首场考试预告")
                } else if (tomorrowFirstCourse != null) {
                    applyEventStyle(isExam = false)
                    views.setTextViewText(
                        R.id.tv_next_badge,
                        endedBadgeText(todayCourses.size, todayExams.size),
                    )
                    views.setTextViewText(R.id.tv_next_title, tomorrowFirstCourse.course.name)
                    val room = tomorrowFirstCourse.course.classroom.ifBlank { "教室待定" }
                    views.setTextViewText(
                        R.id.tv_next_meta,
                        "明日 ${tomorrowFirstCourse.startTimeText}\n$room",
                    )
                    views.setTextViewText(R.id.tv_next_countdown, "明日首节预告")
                } else {
                    val nearestExam = payload.exams
                        .filter { exam ->
                            val endMs = WidgetSnapshotStore.effectiveExamEndEpochMs(exam)
                            endMs == null || endMs > nowMs
                        }
                        .minByOrNull { it.startEpochMs ?: Long.MAX_VALUE }
                    if (nearestExam != null) {
                        applyEventStyle(isExam = true)
                        views.setTextViewText(R.id.tv_next_badge, "近期考试")
                        views.setTextViewText(R.id.tv_next_title, nearestExam.courseName)
                        val whenText = WidgetSnapshotStore.examWhenText(nearestExam, todayMidnight, nowMs)
                        val loc = WidgetSnapshotStore.formatExamLocation(nearestExam.room, nearestExam.seat)
                        views.setTextViewText(R.id.tv_next_meta, "$whenText\n$loc")
                        val countdown = nearestExam.startEpochMs?.let { startMs ->
                            val dayDiff = WidgetSnapshotStore.examDayDiff(startMs, todayMidnight)
                            if (dayDiff > 0) "距离开考还有 ${dayDiff} 天" else null
                        } ?: "考试时间待定"
                        views.setTextViewText(R.id.tv_next_countdown, countdown)
                    } else {
                        applyEventStyle(isExam = false)
                        views.setTextViewText(
                            R.id.tv_next_badge,
                            endedBadgeText(todayCourses.size, todayExams.size),
                        )
                        views.setTextViewText(R.id.tv_next_title, "好好休息吧")
                        views.setTextViewText(R.id.tv_next_meta, "今明两日暂无课程与考试")
                        views.setTextViewText(R.id.tv_next_countdown, "点击查看完整周表")
                    }
                }
            }
            return views
        }

        private fun endedBadgeText(courseCount: Int, examCount: Int): String = when {
            courseCount > 0 && examCount > 0 -> "今日已结束"
            examCount > 0 -> "今日已考完"
            courseCount > 0 -> "今日已结课"
            else -> "今日无安排"
        }

        private fun formatWaitMinutes(waitMin: Long): String {
            if (waitMin < 60) return "${waitMin}分钟"
            val h = waitMin / 60
            val m = waitMin % 60
            return if (m > 0) "${h}小时${m}分钟" else "${h}小时"
        }
    }
}
