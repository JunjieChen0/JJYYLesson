package com.njustschedule.njust_schedule.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import com.njustschedule.njust_schedule.R
import java.util.Calendar

class TodayListWidgetProvider : AppWidgetProvider() {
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
        private val ROW_CONTAINER_IDS = intArrayOf(
            R.id.ll_row_1, R.id.ll_row_2, R.id.ll_row_3, R.id.ll_row_4,
        )
        private val ROW_TIME_IDS = intArrayOf(
            R.id.tv_row_1_time, R.id.tv_row_2_time, R.id.tv_row_3_time, R.id.tv_row_4_time,
        )
        private val ROW_NAME_IDS = intArrayOf(
            R.id.tv_row_1_name, R.id.tv_row_2_name, R.id.tv_row_3_name, R.id.tv_row_4_name,
        )
        private val ROW_ROOM_IDS = intArrayOf(
            R.id.tv_row_1_room, R.id.tv_row_2_room, R.id.tv_row_3_room, R.id.tv_row_4_room,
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
            val views = RemoteViews(context.packageName, R.layout.widget_today_list)
            views.setTextViewText(R.id.tv_today_header, "JJYY课表 · 今日日程")
            views.setTextViewText(R.id.tv_today_badge, "点此打开")
            for (id in ROW_CONTAINER_IDS) {
                views.setViewVisibility(id, View.GONE)
            }
            views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
            views.setTextViewText(R.id.tv_empty_state, "点击打开 JJYY课表 同步最新课表")
            views.setViewVisibility(R.id.tv_today_footer, View.GONE)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_day", 1101),
            )
            return views
        }

        private fun buildRemoteViews(context: Context): RemoteViews {
            val payload = WidgetSnapshotStore.loadPayload(context)
            val isDark = WidgetSnapshotStore.isDarkTheme(context, payload)
            val views = RemoteViews(context.packageName, R.layout.widget_today_list)

            val primaryText = if (isDark) 0xFFF1F5F9.toInt() else 0xFF0F172A.toInt()
            val secondaryText = if (isDark) 0xFF94A3B8.toInt() else 0xFF475569.toInt()
            val accentColor = if (payload?.followTheme == true) {
                blendAccentForTheme(payload.seedColorArgb, isDark)
            } else {
                if (isDark) 0xFF93C5FD.toInt() else 0xFF1D4ED8.toInt()
            }

            views.setInt(
                R.id.widget_root,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_card_dark else R.drawable.widget_card_light,
            )
            views.setInt(
                R.id.tv_today_badge,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_pill_dark else R.drawable.widget_pill_light,
            )
            views.setTextColor(R.id.tv_today_header, primaryText)
            views.setTextColor(R.id.tv_today_badge, accentColor)
            views.setTextColor(R.id.tv_empty_state, secondaryText)
            views.setTextColor(R.id.tv_today_footer, secondaryText)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_day", 1101),
            )

            if (payload == null) {
                views.setTextViewText(R.id.tv_today_header, "JJYY课表 · 今日日程")
                views.setTextViewText(R.id.tv_today_badge, "未同步")
                for (id in ROW_CONTAINER_IDS) {
                    views.setViewVisibility(id, View.GONE)
                }
                views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
                views.setTextViewText(R.id.tv_empty_state, "打开 JJYY课表 登录后自动同步")
                views.setViewVisibility(R.id.tv_today_footer, View.GONE)
                return views
            }

            val nowCal = WidgetSnapshotStore.beijingCalendarNow()
            val nowMs = nowCal.timeInMillis
            val (week, weekday) = WidgetSnapshotStore.currentWeekAndDay(payload, nowCal)
            val month = nowCal.get(Calendar.MONTH) + 1
            val day = nowCal.get(Calendar.DAY_OF_MONTH)
            views.setTextViewText(
                R.id.tv_today_header,
                "${month}月${day}日 周${WidgetSnapshotStore.weekdayChar(weekday)} · 第${week}周",
            )

            val todayMidnight = (nowCal.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val todayCourses = WidgetSnapshotStore.coursesForDate(payload, todayMidnight)
            val activeOrUpcoming = todayCourses.filter { it.endEpochMs > nowMs }
            val displayList = if (activeOrUpcoming.isNotEmpty()) activeOrUpcoming else todayCourses

            views.setTextViewText(R.id.tv_today_badge, "${todayCourses.size} 节课")

            if (displayList.isEmpty()) {
                for (id in ROW_CONTAINER_IDS) {
                    views.setViewVisibility(id, View.GONE)
                }
                val tomorrowMidnight = (todayMidnight.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_MONTH, 1)
                }
                val tomorrowFirst = WidgetSnapshotStore.coursesForDate(payload, tomorrowMidnight).firstOrNull()
                val emptyText = if (tomorrowFirst != null) {
                    val room = if (tomorrowFirst.course.classroom.isNotBlank()) {
                        " · ${tomorrowFirst.course.classroom}"
                    } else {
                        ""
                    }
                    "今日暂无课程，好好休息\n明日首节：${tomorrowFirst.startTimeText} ${tomorrowFirst.course.name}$room"
                } else {
                    "今日暂无课程安排"
                }
                views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
                views.setTextViewText(R.id.tv_empty_state, emptyText)
            } else {
                views.setViewVisibility(R.id.tv_empty_state, View.GONE)
                for (idx in ROW_CONTAINER_IDS.indices) {
                    if (idx < displayList.size) {
                        val occ = displayList[idx]
                        views.setViewVisibility(ROW_CONTAINER_IDS[idx], View.VISIBLE)
                        views.setInt(
                            ROW_CONTAINER_IDS[idx],
                            "setBackgroundResource",
                            if (isDark) R.drawable.widget_item_dark else R.drawable.widget_item_light,
                        )
                        val isEnded = occ.endEpochMs <= nowMs
                        val isOngoing = occ.startEpochMs <= nowMs && occ.endEpochMs > nowMs
                        val timeStr = if (isOngoing) "上课中" else occ.startTimeText
                        views.setTextViewText(ROW_TIME_IDS[idx], timeStr)
                        views.setTextColor(
                            ROW_TIME_IDS[idx],
                            if (isEnded) secondaryText else accentColor,
                        )
                        val titlePrefix = if (occ.course.hasPendingTodo) "• " else ""
                        views.setTextViewText(ROW_NAME_IDS[idx], "$titlePrefix${occ.course.name}")
                        views.setTextColor(
                            ROW_NAME_IDS[idx],
                            if (isEnded) secondaryText else primaryText,
                        )
                        views.setTextViewText(
                            ROW_ROOM_IDS[idx],
                            occ.course.classroom.ifBlank { "待定" },
                        )
                        views.setTextColor(ROW_ROOM_IDS[idx], secondaryText)
                    } else {
                        views.setViewVisibility(ROW_CONTAINER_IDS[idx], View.GONE)
                    }
                }
            }

            val nearestExam = payload.exams.firstOrNull {
                val endMs = it.endEpochMs ?: it.startEpochMs
                endMs == null || endMs > nowMs
            }
            if (displayList.size > ROW_CONTAINER_IDS.size) {
                views.setViewVisibility(R.id.tv_today_footer, View.VISIBLE)
                views.setTextViewText(
                    R.id.tv_today_footer,
                    "还有 ${displayList.size - ROW_CONTAINER_IDS.size} 节课 · 点击查看全部",
                )
            } else if (nearestExam != null) {
                views.setViewVisibility(R.id.tv_today_footer, View.VISIBLE)
                val dayHint = nearestExam.startEpochMs?.let { startMs ->
                    val diffDays = ((startMs - nowMs) / 86_400_000L).toInt().coerceAtLeast(0)
                    when (diffDays) {
                        0 -> "今天"
                        1 -> "明天"
                        else -> "${diffDays}天后"
                    }
                } ?: nearestExam.timeText
                views.setTextViewText(
                    R.id.tv_today_footer,
                    "近期考试：${nearestExam.courseName} ($dayHint)",
                )
                views.setOnClickPendingIntent(
                    R.id.tv_today_footer,
                    WidgetUpdater.buildLaunchAppIntent(context, "exams", 1102),
                )
            } else {
                views.setViewVisibility(R.id.tv_today_footer, View.GONE)
            }

            return views
        }

        fun blendAccentForTheme(seedArgb: Int, isDark: Boolean): Int {
            if (!isDark) return seedArgb
            val r = Color.red(seedArgb)
            val g = Color.green(seedArgb)
            val b = Color.blue(seedArgb)
            val nr = (r + (255 - r) * 0.45f).toInt().coerceIn(0, 255)
            val ng = (g + (255 - g) * 0.45f).toInt().coerceIn(0, 255)
            val nb = (b + (255 - b) * 0.45f).toInt().coerceIn(0, 255)
            return Color.rgb(nr, ng, nb)
        }
    }
}
