package com.njustschedule.njust_schedule.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.widget.RemoteViews
import com.njustschedule.njust_schedule.R
import kotlin.math.min

class WeekOverviewWidgetProvider : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        WidgetUpdater.refreshAll(context)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val editor = context.getSharedPreferences(PREFS_WEEK_STATE, Context.MODE_PRIVATE).edit()
        for (id in appWidgetIds) {
            editor.remove("week_offset_$id")
        }
        editor.apply()
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == WidgetUpdater.ACTION_WIDGET_PINNED) {
            WidgetUpdater.refreshAll(context)
            return
        }
        if (action == ACTION_PREV || action == ACTION_NEXT || action == ACTION_CURRENT) {
            val widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, 0)
            if (widgetId != 0) {
                val prefs = context.getSharedPreferences(PREFS_WEEK_STATE, Context.MODE_PRIVATE)
                val cur = prefs.getInt("week_offset_$widgetId", 0).coerceIn(-8, 8)
                val next = when (action) {
                    ACTION_PREV -> (cur - 1).coerceIn(-8, 8)
                    ACTION_NEXT -> (cur + 1).coerceIn(-8, 8)
                    else -> 0
                }
                prefs.edit().putInt("week_offset_$widgetId", next).apply()
                val manager = AppWidgetManager.getInstance(context)
                updateWidgets(context, manager, intArrayOf(widgetId))
            }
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
        private const val PREFS_WEEK_STATE = "widget_week_state"
        private const val ACTION_PREV = "com.junjie.jjyylesson.WEEK_ACTION_PREV"
        private const val ACTION_NEXT = "com.junjie.jjyylesson.WEEK_ACTION_NEXT"
        private const val ACTION_CURRENT = "com.junjie.jjyylesson.WEEK_ACTION_CURRENT"

        fun updateWidgets(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray,
        ) {
            for (appWidgetId in appWidgetIds) {
                val views = try {
                    buildRemoteViews(AppLocale.localized(context), appWidgetId)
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
            val views = RemoteViews(context.packageName, R.layout.widget_week_overview)
            views.setTextViewText(R.id.btn_week_title, context.getString(R.string.w_week_fallback))
            views.setOnClickPendingIntent(
                R.id.widget_week_root,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_week", 1305),
            )
            return views
        }

        private fun buildRemoteViews(context: Context, appWidgetId: Int): RemoteViews {
            val payload = WidgetSnapshotStore.loadPayload(context)
            val isDark = WidgetSnapshotStore.isDarkTheme(context, payload)
            val views = RemoteViews(context.packageName, R.layout.widget_week_overview)

            val primaryText = if (isDark) 0xFFF1F5F9.toInt() else 0xFF0F172A.toInt()
            val accentColor = if (payload?.followTheme == true) {
                TodayListWidgetProvider.blendAccentForTheme(payload.seedColorArgb, isDark)
            } else {
                if (isDark) 0xFF93C5FD.toInt() else 0xFF1D4ED8.toInt()
            }

            views.setInt(
                R.id.widget_week_root,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_card_dark else R.drawable.widget_card_light,
            )
            val btnBg = if (isDark) R.drawable.widget_item_dark else R.drawable.widget_item_light
            views.setInt(R.id.btn_week_prev, "setBackgroundResource", btnBg)
            views.setInt(R.id.btn_week_next, "setBackgroundResource", btnBg)
            views.setTextColor(R.id.btn_week_prev, primaryText)
            views.setTextColor(R.id.btn_week_next, primaryText)

            views.setOnClickPendingIntent(
                R.id.btn_week_prev,
                weekButtonIntent(context, ACTION_PREV, appWidgetId, 13000 + appWidgetId * 3),
            )
            views.setOnClickPendingIntent(
                R.id.btn_week_title,
                weekButtonIntent(context, ACTION_CURRENT, appWidgetId, 13001 + appWidgetId * 3),
            )
            views.setOnClickPendingIntent(
                R.id.btn_week_next,
                weekButtonIntent(context, ACTION_NEXT, appWidgetId, 13002 + appWidgetId * 3),
            )
            views.setOnClickPendingIntent(
                R.id.iv_week_canvas,
                WidgetUpdater.buildLaunchAppIntent(context, "schedule_week", 1305),
            )

            val nowCal = WidgetSnapshotStore.beijingCalendarNow()
            val (currentWeek, currentWeekday) = if (payload != null) {
                WidgetSnapshotStore.currentWeekAndDay(payload, nowCal)
            } else {
                Pair(1, 1)
            }
            val offset = context.getSharedPreferences(PREFS_WEEK_STATE, Context.MODE_PRIVATE)
                .getInt("week_offset_$appWidgetId", 0)
            val maxWeeks = payload?.totalWeeks ?: 20
            val targetWeek = (currentWeek + offset).coerceIn(1, maxWeeks)

            val titleText = if (payload == null) {
                context.getString(R.string.w_week_not_synced)
            } else if (offset == 0) {
                context.getString(R.string.w_week_current, targetWeek)
            } else {
                context.getString(R.string.w_week_other, targetWeek)
            }
            views.setTextViewText(R.id.btn_week_title, titleText)
            views.setTextColor(
                R.id.btn_week_title,
                if (offset == 0) primaryText else accentColor,
            )

            val bmp = renderWeekBitmap(
                context = context,
                payload = payload,
                targetWeek = targetWeek,
                highlightWeekday = if (targetWeek == currentWeek) currentWeekday else -1,
                isDark = isDark,
                accentColor = accentColor,
            )
            views.setImageViewBitmap(R.id.iv_week_canvas, bmp)
            return views
        }

        private fun weekButtonIntent(
            context: Context,
            action: String,
            widgetId: Int,
            requestCode: Int,
        ): PendingIntent {
            val intent = Intent(context, WeekOverviewWidgetProvider::class.java).apply {
                this.action = action
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
            }
            return PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun renderWeekBitmap(
            context: Context,
            payload: SnapshotPayload?,
            targetWeek: Int,
            highlightWeekday: Int,
            isDark: Boolean,
            accentColor: Int,
        ): Bitmap {
            val w = 480
            val h = 312
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)

            val headerHeight = 26f
            val axisWidth = 22f
            val colW = (w - axisWidth) / 7f
            val rowH = (h - headerHeight) / 13f

            val gridPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (isDark) 0x22FFFFFF else 0x1F64748B
                strokeWidth = 1f
            }
            val highlightPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = (accentColor and 0x00FFFFFF) or 0x1E000000
            }
            val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = 13f
                textAlign = Paint.Align.CENTER
                isFakeBoldText = true
            }
            val axisPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = 10f
                textAlign = Paint.Align.CENTER
                color = if (isDark) 0xFF94A3B8.toInt() else 0xFF64748B.toInt()
            }

            val dayLabels = Array(7) { WidgetSnapshotStore.weekdayChar(context, it + 1) }
            for (d in 0 until 7) {
                val left = axisWidth + d * colW
                if (d + 1 == highlightWeekday) {
                    canvas.drawRoundRect(
                        RectF(left + 1f, 2f, left + colW - 1f, h - 2f),
                        8f,
                        8f,
                        highlightPaint,
                    )
                }
                headerPaint.color = if (d + 1 == highlightWeekday) {
                    accentColor
                } else if (isDark) {
                    0xFFE2E8F0.toInt()
                } else {
                    0xFF334155.toInt()
                }
                canvas.drawText(dayLabels[d], left + colW / 2f, headerHeight - 8f, headerPaint)
                canvas.drawLine(left, headerHeight, left, h.toFloat(), gridPaint)
            }

            for (sec in 1..13) {
                val y = headerHeight + (sec - 1) * rowH
                canvas.drawLine(axisWidth, y, w.toFloat(), y, gridPaint)
                if (sec == 1 || sec == 4 || sec == 6 || sec == 8 || sec == 11) {
                    canvas.drawText("$sec", axisWidth / 2f, y + rowH * 0.72f, axisPaint)
                }
            }

            if (payload == null) return bmp

            val activeCourses = payload.courses.filter { it.weeks.contains(targetWeek) }
            val blockPaint = Paint(Paint.ANTI_ALIAS_FLAG)
            val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = 10.5f
                isFakeBoldText = true
            }

            for (course in activeCourses) {
                val d = (course.weekday - 1).coerceIn(0, 6)
                val startSec = if (course.startSection == 14) 5 else course.startSection.coerceIn(1, 13)
                val endSec = if (course.endSection == 14) 6 else course.endSection.coerceIn(startSec, 13)

                val left = axisWidth + d * colW + 2f
                val right = axisWidth + (d + 1) * colW - 2f
                val top = headerHeight + (startSec - 1) * rowH + 1.5f
                val bottom = headerHeight + endSec * rowH - 1.5f

                blockPaint.color = if (isDark) course.darkColorArgb else course.lightColorArgb
                canvas.drawRoundRect(RectF(left, top, right, bottom), 7f, 7f, blockPaint)

                textPaint.color = if (isDark) course.darkFgArgb else course.lightFgArgb
                val maxChars = min(course.name.length, 4)
                val line1 = course.name.substring(0, maxChars)
                canvas.drawText(line1, left + 4f, top + 13f, textPaint)
                if (course.name.length > 4 && (bottom - top) >= 28f) {
                    val line2End = min(course.name.length, 8)
                    val line2 = course.name.substring(4, line2End)
                    canvas.drawText(line2, left + 4f, top + 25f, textPaint)
                }
            }
            return bmp
        }
    }
}
