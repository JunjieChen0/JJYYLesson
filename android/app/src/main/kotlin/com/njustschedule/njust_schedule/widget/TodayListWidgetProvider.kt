package com.njustschedule.njust_schedule.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.njustschedule.njust_schedule.R
import java.util.Calendar

internal data class TodayAgendaItem(
    val isExam: Boolean,
    val examId: String?,
    val startEpochMs: Long,
    val endEpochMs: Long,
    val startTimeText: String,
    val title: String,
    val location: String,
    val launchRoute: String,
)

internal data class TodayAgendaResult(
    val displayList: List<TodayAgendaItem>,
    val todayCoursesCount: Int,
    val todayExamsCount: Int,
    val todayMidnight: Calendar,
)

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
        fun updateWidgets(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray,
        ) {
            for (appWidgetId in appWidgetIds) {
                val localized = AppLocale.localized(context)
                val views = try {
                    buildRemoteViews(localized, appWidgetId)
                } catch (_: Throwable) {
                    buildFallbackViews(localized)
                }
                try {
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                    @Suppress("DEPRECATION")
                    appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.lv_today_items)
                } catch (_: Throwable) {
                }
            }
        }

        internal fun computeTodayAgenda(
            context: Context,
            payload: SnapshotPayload,
            nowCal: Calendar,
        ): TodayAgendaResult {
            val nowMs = nowCal.timeInMillis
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
                        location = occ.course.classroom.ifBlank { context.getString(R.string.w_tbd) },
                        launchRoute = "schedule_day",
                    )
                } + todayExams.map { occ ->
                    TodayAgendaItem(
                        isExam = true,
                        examId = occ.exam.id.ifBlank { null },
                        startEpochMs = occ.startEpochMs,
                        endEpochMs = occ.endEpochMs,
                        startTimeText = occ.startTimeText,
                        title = context.getString(R.string.w_exam_prefix, occ.exam.courseName),
                        location = WidgetSnapshotStore.formatExamLocation(context, occ.exam.room, occ.exam.seat),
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
            return TodayAgendaResult(
                displayList = displayList,
                todayCoursesCount = todayCourses.size,
                todayExamsCount = todayExams.size,
                todayMidnight = todayMidnight,
            )
        }

        private fun buildFallbackViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_today_list)
            views.setTextViewText(R.id.tv_today_header, context.getString(R.string.w_today_header))
            views.setTextViewText(R.id.tv_today_badge, context.getString(R.string.w_tap_open))
            views.setViewVisibility(R.id.lv_today_items, View.GONE)
            views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
            views.setTextViewText(R.id.tv_empty_state, context.getString(R.string.w_tap_open_sync))
            views.setViewVisibility(R.id.tv_today_footer, View.GONE)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_day", 1101),
            )
            return views
        }

        private fun buildRemoteViews(context: Context, appWidgetId: Int): RemoteViews {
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

            val serviceIntent = Intent(context, TodayListWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            @Suppress("DEPRECATION")
            views.setRemoteAdapter(R.id.lv_today_items, serviceIntent)
            views.setPendingIntentTemplate(
                R.id.lv_today_items,
                WidgetUpdater.buildLaunchAppTemplateIntent(context, 1115),
            )
            views.setEmptyView(R.id.lv_today_items, R.id.tv_empty_state)

            if (payload == null) {
                views.setTextViewText(R.id.tv_today_header, context.getString(R.string.w_today_header))
                views.setTextViewText(R.id.tv_today_badge, context.getString(R.string.w_not_synced))
                views.setViewVisibility(R.id.lv_today_items, View.GONE)
                views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
                views.setTextViewText(R.id.tv_empty_state, context.getString(R.string.w_open_login_sync))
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
                context.getString(R.string.w_today_date, month, day, WidgetSnapshotStore.weekdayChar(context, weekday), week),
            )

            val agenda = computeTodayAgenda(context, payload, nowCal)
            val badgeText = when {
                agenda.todayCoursesCount > 0 && agenda.todayExamsCount > 0 ->
                    context.getString(R.string.w_badge_both, agenda.todayCoursesCount, agenda.todayExamsCount)
                agenda.todayExamsCount > 0 -> context.getString(R.string.w_badge_exams, agenda.todayExamsCount)
                agenda.todayCoursesCount > 0 -> context.getString(R.string.w_badge_classes, agenda.todayCoursesCount)
                else -> context.getString(R.string.w_badge_none)
            }
            views.setTextViewText(R.id.tv_today_badge, badgeText)

            if (agenda.displayList.isEmpty()) {
                views.setViewVisibility(R.id.lv_today_items, View.GONE)
                val tomorrowMidnight = (agenda.todayMidnight.clone() as Calendar).apply {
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
                            " · ${WidgetSnapshotStore.formatExamLocation(context, tomorrowFirstExam.exam.room, tomorrowFirstExam.exam.seat)}"
                        } else {
                            ""
                        }
                        context.getString(R.string.w_empty_tomorrow_exam, tomorrowFirstExam.startTimeText, tomorrowFirstExam.exam.courseName, locSuffix)
                    }
                    tomorrowFirstCourse != null -> {
                        val room = if (tomorrowFirstCourse.course.classroom.isNotBlank()) {
                            " · ${tomorrowFirstCourse.course.classroom}"
                        } else {
                            ""
                        }
                        context.getString(R.string.w_empty_tomorrow_class, tomorrowFirstCourse.startTimeText, tomorrowFirstCourse.course.name, room)
                    }
                    else -> context.getString(R.string.w_empty_today)
                }
                views.setViewVisibility(R.id.tv_empty_state, View.VISIBLE)
                views.setTextViewText(R.id.tv_empty_state, emptyText)
            } else {
                views.setViewVisibility(R.id.lv_today_items, View.VISIBLE)
                views.setViewVisibility(R.id.tv_empty_state, View.GONE)
            }

            val shownExamIds = agenda.displayList
                .mapNotNull { it.examId }
                .toSet()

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
                    context.getString(
                        R.string.w_upcoming_exam_footer,
                        nearestExam.courseName,
                        WidgetSnapshotStore.examWhenText(context, nearestExam, agenda.todayMidnight, nowMs),
                    ),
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
