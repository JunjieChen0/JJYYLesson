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
import java.util.Locale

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
        private data class TodayAgendaItem(
            val isExam: Boolean,
            val examId: String?,
            val startEpochMs: Long,
            val endEpochMs: Long,
            val startTimeText: String,
            val title: String,
            val location: String,
            val launchRoute: String,
        )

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
            views.setTextViewText(R.id.tv_today_header, "JJYY · 今日课程与考试")
            views.setTextViewText(R.id.tv_today_badge, "点此打开")
            for (id in ROW_CONTAINER_IDS) {
                views.setViewVisibility(id, View.GONE)
            }
            views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
            views.setTextViewText(R.id.tv_empty_state, "点击打开 JJYY课表 同步最新课表与考试")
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
            val examAccent = if (isDark) 0xFFFCA5A5.toInt() else 0xFFDC2626.toInt()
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
                views.setTextViewText(R.id.tv_today_header, "JJYY · 今日课程与考试")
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
            val todayExams = WidgetSnapshotStore.examsForDate(payload, todayMidnight)

            val allTodayItems = (
                todayCourses.map { occ ->
                    val titlePrefix = if (occ.course.hasPendingTodo) "• " else ""
                    TodayAgendaItem(
                        isExam = false,
                        examId = null,
                        startEpochMs = occ.startEpochMs,
                        endEpochMs = occ.endEpochMs,
                        startTimeText = occ.startTimeText,
                        title = "$titlePrefix${occ.course.name}",
                        location = occ.course.classroom.ifBlank { "待定" },
                        launchRoute = "schedule_day",
                    )
                } + todayExams.map { occ ->
                    TodayAgendaItem(
                        isExam = true,
                        examId = occ.exam.id.ifBlank { null },
                        startEpochMs = occ.startEpochMs,
                        endEpochMs = occ.endEpochMs,
                        startTimeText = occ.startTimeText,
                        title = "[考] ${occ.exam.courseName}",
                        location = formatExamLocation(occ.exam.room, occ.exam.seat),
                        launchRoute = "exams",
                    )
                }
                ).sortedWith(
                compareBy<TodayAgendaItem>(
                    { it.startEpochMs },
                    { if (it.isExam) 0 else 1 },
                    { it.endEpochMs },
                ),
            )

            val activeOrUpcoming = allTodayItems.filter { it.endEpochMs > nowMs }
            val displayList = if (activeOrUpcoming.isNotEmpty()) activeOrUpcoming else allTodayItems

            val badgeText = when {
                todayCourses.isNotEmpty() && todayExams.isNotEmpty() ->
                    "${todayCourses.size}课 · ${todayExams.size}考"
                todayExams.isNotEmpty() -> "${todayExams.size} 场考试"
                todayCourses.isNotEmpty() -> "${todayCourses.size} 节课"
                else -> "无安排"
            }
            views.setTextViewText(R.id.tv_today_badge, badgeText)

            if (displayList.isEmpty()) {
                for (id in ROW_CONTAINER_IDS) {
                    views.setViewVisibility(id, View.GONE)
                }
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
                val emptyText = when {
                    pickTomorrowExam && tomorrowFirstExam != null -> {
                        val hasLoc = tomorrowFirstExam.exam.room.isNotBlank() || tomorrowFirstExam.exam.seat.isNotBlank()
                        val locSuffix = if (hasLoc) {
                            " · ${formatExamLocation(tomorrowFirstExam.exam.room, tomorrowFirstExam.exam.seat)}"
                        } else {
                            ""
                        }
                        "今日暂无课程与考试\n明日首场考试：${tomorrowFirstExam.startTimeText} ${tomorrowFirstExam.exam.courseName}$locSuffix"
                    }
                    tomorrowFirstCourse != null -> {
                        val room = if (tomorrowFirstCourse.course.classroom.isNotBlank()) {
                            " · ${tomorrowFirstCourse.course.classroom}"
                        } else {
                            ""
                        }
                        "今日暂无课程与考试，好好休息\n明日首节：${tomorrowFirstCourse.startTimeText} ${tomorrowFirstCourse.course.name}$room"
                    }
                    else -> "今日暂无课程与考试安排"
                }
                views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
                views.setTextViewText(R.id.tv_empty_state, emptyText)
            } else {
                views.setViewVisibility(R.id.tv_empty_state, View.GONE)
                for (idx in ROW_CONTAINER_IDS.indices) {
                    if (idx < displayList.size) {
                        val item = displayList[idx]
                        views.setViewVisibility(ROW_CONTAINER_IDS[idx], View.VISIBLE)
                        val rowBg = if (item.isExam) {
                            if (isDark) R.drawable.widget_exam_item_dark else R.drawable.widget_exam_item_light
                        } else {
                            if (isDark) R.drawable.widget_item_dark else R.drawable.widget_item_light
                        }
                        views.setInt(ROW_CONTAINER_IDS[idx], "setBackgroundResource", rowBg)

                        val isEnded = item.endEpochMs <= nowMs
                        val isOngoing = item.startEpochMs <= nowMs && item.endEpochMs > nowMs
                        val timeStr = if (isOngoing) {
                            if (item.isExam) "考试中" else "上课中"
                        } else {
                            item.startTimeText
                        }
                        views.setTextViewText(ROW_TIME_IDS[idx], timeStr)
                        views.setTextColor(
                            ROW_TIME_IDS[idx],
                            when {
                                isEnded -> secondaryText
                                item.isExam -> examAccent
                                else -> accentColor
                            },
                        )
                        views.setTextViewText(ROW_NAME_IDS[idx], item.title)
                        views.setTextColor(
                            ROW_NAME_IDS[idx],
                            if (isEnded) secondaryText else primaryText,
                        )
                        views.setTextViewText(ROW_ROOM_IDS[idx], item.location)
                        views.setTextColor(ROW_ROOM_IDS[idx], secondaryText)
                        views.setOnClickPendingIntent(
                            ROW_CONTAINER_IDS[idx],
                            WidgetUpdater.buildLaunchAppIntent(
                                context,
                                item.launchRoute,
                                if (item.isExam) 1120 + idx else 1110 + idx,
                            ),
                        )
                    } else {
                        views.setViewVisibility(ROW_CONTAINER_IDS[idx], View.GONE)
                    }
                }
            }

            val shownExamIds = displayList.take(ROW_CONTAINER_IDS.size)
                .mapNotNull { it.examId }
                .toSet()

            if (displayList.size > ROW_CONTAINER_IDS.size) {
                val hidden = displayList.drop(ROW_CONTAINER_IDS.size)
                val hiddenCourses = hidden.count { !it.isExam }
                val hiddenExams = hidden.count { it.isExam }
                val (moreText, moreRoute, moreReqCode) = when {
                    hiddenCourses > 0 && hiddenExams > 0 -> Triple(
                        "还有 ${hiddenCourses} 节课、${hiddenExams} 场考试 · 点击查看全部",
                        "schedule_day",
                        1103,
                    )
                    hiddenExams > 0 -> Triple(
                        "还有 ${hiddenExams} 场考试 · 点击查看全部",
                        "exams",
                        1102,
                    )
                    else -> Triple(
                        "还有 ${hiddenCourses} 节课 · 点击查看全部",
                        "schedule_day",
                        1103,
                    )
                }
                views.setViewVisibility(R.id.tv_today_footer, View.VISIBLE)
                views.setTextViewText(R.id.tv_today_footer, moreText)
                views.setOnClickPendingIntent(
                    R.id.tv_today_footer,
                    WidgetUpdater.buildLaunchAppIntent(context, moreRoute, moreReqCode),
                )
            } else {
                val nearestExam = payload.exams
                    .filter { exam ->
                        val endMs = WidgetSnapshotStore.effectiveExamEndEpochMs(exam)
                        val notFinished = endMs == null || endMs > nowMs
                        val notAlreadyShown = exam.id.isBlank() || exam.id !in shownExamIds
                        notFinished && notAlreadyShown
                    }
                    .minByOrNull { it.startEpochMs ?: Long.MAX_VALUE }
                if (nearestExam != null) {
                    views.setViewVisibility(R.id.tv_today_footer, View.VISIBLE)
                    views.setTextViewText(
                        R.id.tv_today_footer,
                        "近期考试：${nearestExam.courseName} · ${examWhenText(nearestExam, todayMidnight, nowMs)}",
                    )
                    views.setOnClickPendingIntent(
                        R.id.tv_today_footer,
                        WidgetUpdater.buildLaunchAppIntent(context, "exams", 1102),
                    )
                } else {
                    views.setViewVisibility(R.id.tv_today_footer, View.GONE)
                }
            }

            return views
        }

        private fun formatExamLocation(room: String, seat: String): String {
            val cleanRoom = room.trim()
            val rawSeat = seat.trim()
            val cleanSeat = when {
                rawSeat.isEmpty() -> ""
                rawSeat.endsWith("座") -> rawSeat
                else -> "${rawSeat}座"
            }
            return when {
                cleanRoom.isNotEmpty() && cleanSeat.isNotEmpty() -> "$cleanRoom · $cleanSeat"
                cleanRoom.isNotEmpty() -> cleanRoom
                cleanSeat.isNotEmpty() -> cleanSeat
                else -> "考场待定"
            }
        }

        /**
         * Exam timing aligned to the exam's own Beijing date and clock time, e.g.
         * "明天 09:00" or "6月15日 14:00". Day labels compare calendar dates, not
         * 24-hour spans, so an exam at 09:00 tomorrow reads "明天" even at 20:00 today.
         */
        private fun examWhenText(exam: SnapshotExam, todayMidnight: Calendar, nowMs: Long): String {
            val startMs = exam.startEpochMs ?: return exam.timeText.ifBlank { "时间待定" }
            val endMs = exam.endEpochMs
            if (startMs <= nowMs && (endMs == null || endMs > nowMs)) return "考试进行中"

            val startCal = (todayMidnight.clone() as Calendar).apply { timeInMillis = startMs }
            val clock = String.format(
                Locale.CHINA,
                "%02d:%02d",
                startCal.get(Calendar.HOUR_OF_DAY),
                startCal.get(Calendar.MINUTE),
            )
            val startMidnight = (startCal.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val dayDiff = Math.round(
                (startMidnight.timeInMillis - todayMidnight.timeInMillis) / 86_400_000.0,
            ).toInt()
            val day = when (dayDiff) {
                0 -> "今天"
                1 -> "明天"
                2 -> "后天"
                else -> "${startCal.get(Calendar.MONTH) + 1}月${startCal.get(Calendar.DAY_OF_MONTH)}日"
            }
            return "$day $clock"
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
