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
                val title = intent.getStringExtra(EXTRA_TITLE)
                    ?: AppLocale.localized(context).getString(R.string.reminder_default_title)
                val body = intent.getStringExtra(EXTRA_BODY) ?: ""
                val route = intent.getStringExtra(EXTRA_ROUTE) ?: "schedule_day"
                if (reminderId.isBlank() || !WidgetSnapshotStore.wasReminderFired(context, reminderId)) {
                    if (reminderId.isNotBlank()) {
                        WidgetSnapshotStore.markReminderFired(context, reminderId)
                    }
                    showNotification(context, kind, title, body, route, reminderId.hashCode())
                }
                showOtherDueReminders(context, intent.getLongExtra(EXTRA_TRIGGER_AT, Long.MAX_VALUE))
                scheduleNextReminder(context)
            }

            WidgetUpdater.ACTION_WIDGET_TICK -> {
                WidgetUpdater.refreshAll(context)
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            // Sent when the user allows exact alarms: replace the inexact ones.
            ACTION_EXACT_ALARM_ALLOWED,
            -> {
                WidgetUpdater.refreshAll(context)
                scheduleNextReminder(context)
            }
        }
    }

    companion object {
        const val ACTION_FIRE_REMINDER = "com.junjie.jjyylesson.ACTION_FIRE_REMINDER"
        private const val ACTION_EXACT_ALARM_ALLOWED =
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"
        private const val EXTRA_TRIGGER_AT = "reminder_trigger_at"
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
        private const val CHANNEL_AGENDA = "jjyy_agenda_reminder"
        private const val CHANNEL_POWER = "jjyy_dorm_power"

        /**
         * One alarm covers every reminder due since [firstTriggerMs]: those for
         * the same moment, and those that passed while the alarm was delayed.
         */
        private fun showOtherDueReminders(context: Context, firstTriggerMs: Long) {
            val payload = WidgetSnapshotStore.loadPayload(context) ?: return
            val nowMs = System.currentTimeMillis()
            for (item in payload.reminders) {
                if (item.triggerAtEpochMs < firstTriggerMs || item.triggerAtEpochMs > nowMs) continue
                if (WidgetSnapshotStore.wasReminderFired(context, item.id)) continue
                WidgetSnapshotStore.markReminderFired(context, item.id)
                showNotification(
                    context,
                    item.kind,
                    item.title,
                    item.body,
                    item.launchRoute,
                    item.id.hashCode(),
                )
            }
        }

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
                it.triggerAtEpochMs > nowMs &&
                    !WidgetSnapshotStore.wasReminderFired(context, it.id)
            } ?: return

            val fireIntent = Intent(context, ScheduleReminderReceiver::class.java).apply {
                action = ACTION_FIRE_REMINDER
                putExtra(EXTRA_REMINDER_ID, next.id)
                putExtra(EXTRA_TRIGGER_AT, next.triggerAtEpochMs)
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
            val lc = AppLocale.localized(context)
            return showNotification(
                context = context,
                kind = "course",
                title = lc.getString(R.string.test_notif_title),
                body = lc.getString(R.string.test_notif_body),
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
            ensureChannels(context, nm)

            val channelId = when (kind) {
                "exam" -> CHANNEL_EXAM
                "score" -> CHANNEL_SCORE_ALERT
                "diff" -> CHANNEL_DIFF_ALERT
                "sync_status" -> CHANNEL_SYNC_STATUS
                "library" -> CHANNEL_LIBRARY_ALERT
                "agenda" -> CHANNEL_AGENDA
                "power" -> CHANNEL_POWER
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
                    .setContentTitle(AppLocale.localized(context).getString(R.string.score_public_title))
                    .setContentText(AppLocale.localized(context).getString(R.string.score_public_body))
                    .setAutoCancel(true)
                    .build()
                builder
                    .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                    .setPublicVersion(publicNotif)
            }

            nm.notify(notificationId, builder.build())
            return true
        }

        /** Creates the channels, or renames existing ones to the current app language. */
        fun ensureChannels(context: Context, nm: NotificationManager) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val lc = AppLocale.localized(context)
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_COURSE,
                    lc.getString(R.string.ch_course_name),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = lc.getString(R.string.ch_course_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_EXAM,
                    lc.getString(R.string.ch_exam_name),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = lc.getString(R.string.ch_exam_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_SCORE_ALERT,
                    lc.getString(R.string.ch_score_name),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = lc.getString(R.string.ch_score_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_DIFF_ALERT,
                    lc.getString(R.string.ch_diff_name),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ).apply {
                    description = lc.getString(R.string.ch_diff_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_SYNC_STATUS,
                    lc.getString(R.string.ch_sync_name),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = lc.getString(R.string.ch_sync_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_LIBRARY_ALERT,
                    lc.getString(R.string.ch_library_name),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ).apply {
                    description = lc.getString(R.string.ch_library_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_AGENDA,
                    lc.getString(R.string.ch_agenda_name),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = lc.getString(R.string.ch_agenda_desc)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_POWER,
                    lc.getString(R.string.ch_power_name),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ).apply {
                    description = lc.getString(R.string.ch_power_desc)
                },
            )
        }
    }
}
