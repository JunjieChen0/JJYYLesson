package com.njustschedule.njust_schedule.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import com.njustschedule.njust_schedule.MainActivity

object WidgetUpdater {
    const val ACTION_WIDGET_TICK = "com.junjie.jjyylesson.ACTION_WIDGET_TICK"
    const val ACTION_WIDGET_PINNED = "com.junjie.jjyylesson.ACTION_WIDGET_PINNED"
    const val EXTRA_LAUNCH_ROUTE = "jjyy_launch_route"

    fun getInstalledCounts(context: Context): Map<String, Int> {
        return try {
            val manager = AppWidgetManager.getInstance(context)
            mapOf(
                "today_list" to manager.getAppWidgetIds(
                    ComponentName(context, TodayListWidgetProvider::class.java),
                ).size,
                "next_course" to manager.getAppWidgetIds(
                    ComponentName(context, NextCourseWidgetProvider::class.java),
                ).size,
                "week_overview" to manager.getAppWidgetIds(
                    ComponentName(context, WeekOverviewWidgetProvider::class.java),
                ).size,
            )
        } catch (_: Throwable) {
            mapOf(
                "today_list" to 0,
                "next_course" to 0,
                "week_overview" to 0,
            )
        }
    }

    fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)

        val todayIds = manager.getAppWidgetIds(
            ComponentName(context, TodayListWidgetProvider::class.java),
        )
        if (todayIds.isNotEmpty()) {
            TodayListWidgetProvider.updateWidgets(context, manager, todayIds)
        }

        val nextIds = manager.getAppWidgetIds(
            ComponentName(context, NextCourseWidgetProvider::class.java),
        )
        if (nextIds.isNotEmpty()) {
            NextCourseWidgetProvider.updateWidgets(context, manager, nextIds)
        }

        val weekIds = manager.getAppWidgetIds(
            ComponentName(context, WeekOverviewWidgetProvider::class.java),
        )
        if (weekIds.isNotEmpty()) {
            WeekOverviewWidgetProvider.updateWidgets(context, manager, weekIds)
        }

        val payload = WidgetSnapshotStore.loadPayload(context)
        LiveCourseNotificationManager.updateFromSnapshot(context, payload)

        val hasAnyWidget = todayIds.isNotEmpty() || nextIds.isNotEmpty() || weekIds.isNotEmpty()
        val liveEnabled = payload?.liveCourseNotificationEnabled == true
        if (hasAnyWidget || liveEnabled) {
            scheduleNextWidgetTick(context)
        } else {
            cancelWidgetTick(context)
        }
    }

    fun buildLaunchAppIntent(
        context: Context,
        route: String,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_LAUNCH_ROUTE, route)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun buildLaunchAppTemplateIntent(
        context: Context,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, requestCode, intent, flags)
    }

    fun canTickExactly(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        return alarmManager?.canScheduleExactAlarms() == true
    }

    private fun scheduleNextWidgetTick(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: return
        val payload = WidgetSnapshotStore.loadPayload(context)
        val triggerAtMs = WidgetSnapshotStore.nextWidgetRefreshEpochMs(payload)
        val pending = widgetTickPendingIntent(context)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC,
                        triggerAtMs,
                        pending,
                    )
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC,
                        triggerAtMs,
                        pending,
                    )
                }
            } else {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC,
                    triggerAtMs,
                    pending,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC, triggerAtMs, pending)
        } catch (_: Exception) {
        }
    }

    private fun cancelWidgetTick(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: return
        alarmManager.cancel(widgetTickPendingIntent(context))
    }

    private fun widgetTickPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, ScheduleReminderReceiver::class.java).apply {
            action = ACTION_WIDGET_TICK
        }
        return PendingIntent.getBroadcast(
            context,
            4010,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
