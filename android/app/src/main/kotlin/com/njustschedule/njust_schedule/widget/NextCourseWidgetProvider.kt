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
            views.setTextViewText(R.id.tv_next_title, "点击同步课表")
            views.setTextViewText(R.id.tv_next_meta, "登录后自动显示下一节课")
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
            val accentColor = if (payload?.followTheme == true) {
                TodayListWidgetProvider.blendAccentForTheme(payload.seedColorArgb, isDark)
            } else {
                if (isDark) 0xFF93C5FD.toInt() else 0xFF1D4ED8.toInt()
            }

            views.setInt(
                R.id.widget_next_root,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_card_dark else R.drawable.widget_card_light,
            )
            views.setInt(
                R.id.tv_next_badge,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_pill_dark else R.drawable.widget_pill_light,
            )
            views.setTextColor(R.id.tv_next_badge, accentColor)
            views.setTextColor(R.id.tv_next_title, primaryText)
            views.setTextColor(R.id.tv_next_meta, secondaryText)
            views.setTextColor(R.id.tv_next_countdown, accentColor)
            views.setOnClickPendingIntent(
                R.id.widget_next_root,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_day", 1201),
            )

            if (payload == null) {
                views.setTextViewText(R.id.tv_next_badge, "JJYY课表")
                views.setTextViewText(R.id.tv_next_title, "点击同步课表")
                views.setTextViewText(R.id.tv_next_meta, "登录后自动显示下一节课")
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
            val ongoing = todayCourses.firstOrNull { it.startEpochMs <= nowMs && it.endEpochMs > nowMs }
            val nextToday = todayCourses.firstOrNull { it.startEpochMs > nowMs }

            if (ongoing != null) {
                val remainMin = max(1L, (ongoing.endEpochMs - nowMs) / 60_000L)
                views.setTextViewText(R.id.tv_next_badge, "上课中")
                views.setTextViewText(R.id.tv_next_title, ongoing.course.name)
                val room = ongoing.course.classroom.ifBlank { "教室待定" }
                views.setTextViewText(
                    R.id.tv_next_meta,
                    "${ongoing.startTimeText}-${ongoing.endTimeText}\n$room",
                )
                views.setTextViewText(R.id.tv_next_countdown, "距离下课约 ${remainMin} 分钟")
            } else if (nextToday != null) {
                val waitMin = max(1L, (nextToday.startEpochMs - nowMs) / 60_000L)
                val waitText = if (waitMin >= 60) {
                    val h = waitMin / 60
                    val m = waitMin % 60
                    if (m > 0) "${h}小时${m}分钟后上课" else "${h}小时后上课"
                } else {
                    "${waitMin}分钟后上课"
                }
                views.setTextViewText(R.id.tv_next_badge, "下一节课")
                views.setTextViewText(R.id.tv_next_title, nextToday.course.name)
                val room = nextToday.course.classroom.ifBlank { "教室待定" }
                views.setTextViewText(
                    R.id.tv_next_meta,
                    "${nextToday.startTimeText}-${nextToday.endTimeText}\n$room",
                )
                views.setTextViewText(R.id.tv_next_countdown, waitText)
            } else {
                val tomorrowMidnight = (todayMidnight.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_MONTH, 1)
                }
                val tomorrowFirst = WidgetSnapshotStore.coursesForDate(payload, tomorrowMidnight).firstOrNull()
                views.setTextViewText(
                    R.id.tv_next_badge,
                    if (todayCourses.isEmpty()) "今日无课" else "今日已结课",
                )
                if (tomorrowFirst != null) {
                    views.setTextViewText(R.id.tv_next_title, tomorrowFirst.course.name)
                    val room = tomorrowFirst.course.classroom.ifBlank { "教室待定" }
                    views.setTextViewText(
                        R.id.tv_next_meta,
                        "明日 ${tomorrowFirst.startTimeText}\n$room",
                    )
                    views.setTextViewText(R.id.tv_next_countdown, "明日首节预告")
                } else {
                    views.setTextViewText(R.id.tv_next_title, "好好休息吧")
                    views.setTextViewText(R.id.tv_next_meta, "明后两日暂无待上课程")
                    views.setTextViewText(R.id.tv_next_countdown, "点击查看完整周表")
                }
            }
            return views
        }
    }
}
