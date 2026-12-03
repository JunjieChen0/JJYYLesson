package com.njustschedule.njust_schedule.widget

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.njustschedule.njust_schedule.R

class ScheduleReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_FIRE_REMINDER -> {
                val reminderId = intent.getStringExtra(EXTRA_REMINDER_ID) ?: ""
                val kind = intent.getStringExtra(EXTRA_KIND) ?: "course"
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "上课提醒"
                val body = intent.getStringExtra(EXTRA_BODY) ?: ""
                val route = intent.getStringExtra(EXTRA_ROUTE) ?: "schedule_day"
                if (reminderId.isBlank() || !WidgetSnapshotStore.wasReminderFired(context, reminderId)) {
                    if (reminderId.isNotBlank()) {
                        WidgetSnapshotStore.markReminderFired(context, reminderId)
                    }
                    showNotification(context, kind, title, body, route, reminderId.hashCode())
                }
                scheduleNextReminder(context)
            }

            WidgetUpdater.ACTION_WIDGET_TICK -> {
                WidgetUpdater.refreshAll(context)
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> {
                WidgetUpdater.refreshAll(context)
                scheduleNextReminder(context)
            }
        }
    }

    companion object {
        const val ACTION_FIRE_REMINDER = "com.junjie.jjyylesson.ACTION_FIRE_REMINDER"
        private const val EXTRA_REMINDER_ID = "reminder_id"
        private const val EXTRA_KIND = "reminder_kind"
        private const val EXTRA_TITLE = "reminder_title"
        private const val EXTRA_BODY = "reminder_body"
        private const val EXTRA_ROUTE = "reminder_route"
        private const val CHANNEL_COURSE = "jjyy_course_reminder"
        private const val CHANNEL_EXAM = "jjyy_exam_reminder"
        private const val CHANNEL_SCORE_ALERT = "jjyy_score_alert"
        private const val CHANNEL_DIFF_ALERT = "jjyy_schedule_diff"
        private const val CHANNEL_SYNC_STATUS = "jjyy_bg_sync_status"
        private const val CHANNEL_LIBRARY_ALERT = "jjyy_library_due"

        fun scheduleNextReminder(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return
            val existingPending = PendingIntent.getBroadcast(
                context,
                5010,
                Intent(context, ScheduleReminderReceiver::class.java).apply {
                    action = ACTION_FIRE_REMINDER
                },
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (existingPending != null) {
                alarmManager.cancel(existingPending)
            }

            val payload = WidgetSnapshotStore.loadPayload(context) ?: return
            val nowMs = System.currentTimeMillis()
            val next = payload.reminders.firstOrNull {
                it.triggerAtEpochMs > nowMs + 1000L &&
                    !WidgetSnapshotStore.wasReminderFired(context, it.id)
            } ?: return

            val fireIntent = Intent(context, ScheduleReminderReceiver::class.java).apply {
                action = ACTION_FIRE_REMINDER
                putExtra(EXTRA_REMINDER_ID, next.id)
                putExtra(EXTRA_KIND, next.kind)
                putExtra(EXTRA_TITLE, next.title)
                putExtra(EXTRA_BODY, next.body)
                putExtra(EXTRA_ROUTE, next.launchRoute)
            }
            val pending = PendingIntent.getBroadcast(
                context,
                5010,
                fireIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    if (alarmManager.canScheduleExactAlarms()) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            next.triggerAtEpochMs,
                            pending,
                        )
                    } else {
                        alarmManager.setAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            next.triggerAtEpochMs,
                            pending,
                        )
                    }
                } else {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        next.triggerAtEpochMs,
                        pending,
                    )
                }
            } catch (_: SecurityException) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    next.triggerAtEpochMs,
                    pending,
                )
            } catch (_: Exception) {
            }
        }

        fun sendTestNotification(context: Context): Boolean {
            return showNotification(
                context = context,
                kind = "course",
                title = "JJYY课表提醒测试",
                body = "通知通道正常！上课与考试前将按你的配置准点提醒",
                route = "schedule_day",
                notificationId = 9001,
            )
        }

        fun postBackgroundAlert(
            context: Context,
            category: String,
            title: String,
            body: String,
            route: String,
        ): Boolean {
            val id = 9100 + ((category + title + body).hashCode() and 0x0FFF)
            return showNotification(
                context = context,
                kind = category,
                title = title,
                body = body,
                route = route,
                notificationId = id,
            )
        }

        fun canPostNotifications(context: Context): Boolean {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !nm.areNotificationsEnabled()) {
                return false
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val granted = ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.POST_NOTIFICATIONS,
                ) == PackageManager.PERMISSION_GRANTED
                if (!granted) return false
            }
            return true
        }

        private fun showNotification(
            context: Context,
            kind: String,
            title: String,
            body: String,
            route: String,
            notificationId: Int,
        ): Boolean {
            if (!canPostNotifications(context)) return false
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return false
            ensureChannels(nm)

            val channelId = when (kind) {
                "exam" -> CHANNEL_EXAM
                "score" -> CHANNEL_SCORE_ALERT
                "diff" -> CHANNEL_DIFF_ALERT
                "sync_status" -> CHANNEL_SYNC_STATUS
                "library" -> CHANNEL_LIBRARY_ALERT
                else -> CHANNEL_COURSE
            }
            val contentIntent = WidgetUpdater.buildLaunchAppIntent(
                context = context,
                route = route,
                requestCode = 6000 + (notificationId and 0xFF),
            )
            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_stat_schedule)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .setContentIntent(contentIntent)

            if (kind == "score") {
                val publicNotif = NotificationCompat.Builder(context, channelId)
                    .setSmallIcon(R.drawable.ic_stat_schedule)
                    .setContentTitle("JJYY课表 · 教务提醒")
                    .setContentText("教务发布了新成绩，解锁屏幕后查看详情")
                    .setAutoCancel(true)
                    .build()
                builder
                    .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                    .setPublicVersion(publicNotif)
            }

            nm.notify(notificationId, builder.build())
            return true
        }

        private fun ensureChannels(nm: NotificationManager) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            if (nm.getNotificationChannel(CHANNEL_COURSE) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_COURSE,
                        "上课前提醒",
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        description = "在每节课开始前准点推送教室与时间提醒"
                    },
                )
            }
            if (nm.getNotificationChannel(CHANNEL_EXAM) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_EXAM,
                        "考试倒计时提醒",
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        description = "在考试前一天与开考前推送考场和座位提醒"
                    },
                )
            }
            if (nm.getNotificationChannel(CHANNEL_SCORE_ALERT) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_SCORE_ALERT,
                        "新出成绩提醒",
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        description = "后台检测到教务新公布成绩时立即通知"
                    },
                )
            }
            if (nm.getNotificationChannel(CHANNEL_DIFF_ALERT) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_DIFF_ALERT,
                        "课表变动提醒",
                        NotificationManager.IMPORTANCE_DEFAULT,
                    ).apply {
                        description = "后台检测到课程增删、换教室或调周次时推送提醒"
                    },
                )
            }
            if (nm.getNotificationChannel(CHANNEL_SYNC_STATUS) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_SYNC_STATUS,
                        "后台同步状态提醒",
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        description = "遇到验证码或登录过期需要手动确认时提醒"
                    },
                )
            }
            if (nm.getNotificationChannel(CHANNEL_LIBRARY_ALERT) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_LIBRARY_ALERT,
                        "图书馆借阅到期提醒",
                        NotificationManager.IMPORTANCE_DEFAULT,
                    ).apply {
                        description = "在图书即将到期前提醒续借或归还"
                    },
                )
            }
        }
    }
}
