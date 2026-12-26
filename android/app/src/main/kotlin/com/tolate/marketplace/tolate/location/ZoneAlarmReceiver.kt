package com.tolate.marketplace.tolate.location

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.os.Build
import androidx.core.app.NotificationCompat
import com.tolate.marketplace.tolate.MainActivity
import com.tolate.marketplace.tolate.R

class ZoneAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val zoneId = intent.getStringExtra(EXTRA_ZONE_ID) ?: return
        when (intent.action) {
            ACTION_TASK_TIME_ALARM -> {
                val taskId = intent.getStringExtra(EXTRA_TASK_ID) ?: return
                val task = LocationZoneStore.loadAllTasks(context).firstOrNull { it.id == taskId } ?: return
                if (task.isCompleted) return
                val zone = LocationZoneStore.getZoneById(context, task.zoneId) ?: return
                if (!zone.isEnabled) return
                val hasLoc = zone.latitude != 0.0 || zone.longitude != 0.0
                val shouldRing = !hasLoc || LocationZoneStore.isInZone(context, zone.id)
                if (shouldRing) {
                    showReminderNotification(context, zone, listOf(task))
                }
                if (task.isDailyRepeat && !task.scheduledTime.isNullOrBlank()) {
                    scheduleSingleTaskAlarm(context, task, forceTomorrow = true)
                }
            }
            ACTION_SNOOZE -> {
                cancelNotification(context, zoneId)
                scheduleNextAlarm(context, zoneId, 30)
            }
            ACTION_MARK_ALL_DONE -> {
                LocationZoneStore.markAllZoneTasksDone(context, zoneId)
                cancelAlarm(context, zoneId)
                cancelNotification(context, zoneId)
            }
            else -> {
                val zone = LocationZoneStore.getZoneById(context, zoneId) ?: return
                if (!zone.isEnabled || !LocationZoneStore.isInZone(context, zoneId)) {
                    cancelAlarm(context, zoneId)
                    return
                }
                val pending = LocationZoneStore.loadPendingTasks(context, zoneId)
                if (pending.isEmpty()) {
                    cancelAlarm(context, zoneId)
                    return
                }
                showReminderNotification(context, zone, pending)
                scheduleNextAlarm(context, zoneId, zone.alarmIntervalMinutes.coerceAtLeast(10))
            }
        }
    }

    companion object {
        const val ACTION_ZONE_ALARM = "com.paribarikkhoroch.ACTION_ZONE_ALARM"
        const val ACTION_TASK_TIME_ALARM = "com.paribarikkhoroch.ACTION_TASK_TIME_ALARM"
        const val ACTION_SNOOZE = "com.paribarikkhoroch.ACTION_ZONE_SNOOZE"
        const val ACTION_MARK_ALL_DONE = "com.paribarikkhoroch.ACTION_ZONE_DONE"
        const val EXTRA_ZONE_ID = "zone_id"
        const val EXTRA_TASK_ID = "task_id"
        private const val ALARM_CHANNEL_ID = "smart_location_alarm_v1"
        private const val QUIET_CHANNEL_ID = "smart_location_quiet_v1"

        fun syncAllTaskTimeAlarms(context: Context) {
            val all = LocationZoneStore.loadAllTasks(context)
            for (t in all) {
                if (!t.isCompleted && !t.scheduledTime.isNullOrBlank()) {
                    scheduleSingleTaskAlarm(context, t, forceTomorrow = false)
                } else {
                    cancelTaskAlarm(context, t.id)
                }
            }
        }

        fun scheduleSingleTaskAlarm(context: Context, task: NativeTask, forceTomorrow: Boolean) {
            val timeStr = task.scheduledTime ?: return
            val parts = timeStr.split(":")
            if (parts.size < 2) return
            val hour = parts[0].toIntOrNull() ?: return
            val minute = parts[1].toIntOrNull() ?: return

            val cal = java.util.Calendar.getInstance()
            val nowMs = cal.timeInMillis
            if (!task.isDailyRepeat && !task.scheduledDateIso.isNullOrBlank()) {
                val dp = task.scheduledDateIso.split("-")
                if (dp.size == 3) {
                    cal.set(java.util.Calendar.YEAR, dp[0].toIntOrNull() ?: cal.get(java.util.Calendar.YEAR))
                    cal.set(java.util.Calendar.MONTH, (dp[1].toIntOrNull() ?: 1) - 1)
                    cal.set(java.util.Calendar.DAY_OF_MONTH, dp[2].toIntOrNull() ?: cal.get(java.util.Calendar.DAY_OF_MONTH))
                }
            }
            cal.set(java.util.Calendar.HOUR_OF_DAY, hour)
            cal.set(java.util.Calendar.MINUTE, minute)
            cal.set(java.util.Calendar.SECOND, 0)
            cal.set(java.util.Calendar.MILLISECOND, 0)

            if (forceTomorrow || (task.isDailyRepeat && cal.timeInMillis <= nowMs)) {
                cal.add(java.util.Calendar.DAY_OF_MONTH, 1)
            }
            if (cal.timeInMillis <= nowMs) return

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = taskAlarmPendingIntent(context, task.id, task.zoneId)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
                }
            } catch (_: Exception) {
                alarmManager.set(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
            }
        }

        fun cancelTaskAlarm(context: Context, taskId: String) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(taskAlarmPendingIntent(context, taskId, ""))
        }

        private fun taskAlarmPendingIntent(context: Context, taskId: String, zoneId: String): PendingIntent {
            val intent = Intent(context, ZoneAlarmReceiver::class.java).apply {
                action = ACTION_TASK_TIME_ALARM
                putExtra(EXTRA_TASK_ID, taskId)
                putExtra(EXTRA_ZONE_ID, zoneId)
            }
            return PendingIntent.getBroadcast(
                context,
                ("task_$taskId").hashCode(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun fireAndSchedule(context: Context, zone: NativeZone) {
            val pending = LocationZoneStore.loadPendingTasks(context, zone.id)
            if (pending.isEmpty()) {
                cancelAlarm(context, zone.id)
                return
            }
            showReminderNotification(context, zone, pending)
            scheduleNextAlarm(context, zone.id, zone.alarmIntervalMinutes.coerceAtLeast(10))
        }

        fun scheduleNextAlarm(context: Context, zoneId: String, delayMinutes: Int) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = alarmPendingIntent(context, zoneId)
            val triggerAt = System.currentTimeMillis() + (delayMinutes * 60_000L)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                }
            } catch (_: Exception) {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        }

        fun cancelAlarm(context: Context, zoneId: String) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(alarmPendingIntent(context, zoneId))
        }

        private fun cancelNotification(context: Context, zoneId: String) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(zoneId.hashCode())
        }

        private fun alarmPendingIntent(context: Context, zoneId: String): PendingIntent {
            val intent = Intent(context, ZoneAlarmReceiver::class.java).apply {
                action = ACTION_ZONE_ALARM
                putExtra(EXTRA_ZONE_ID, zoneId)
            }
            return PendingIntent.getBroadcast(
                context,
                zoneId.hashCode(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(ALARM_CHANNEL_ID) == null) {
                val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                val ch = NotificationChannel(
                    ALARM_CHANNEL_ID,
                    "à¦²à§‹à¦•à§‡à¦¶à¦¨ à¦°à¦¿à¦®à¦¾à¦‡à¦¨à§à¦¡à¦¾à¦° à¦…à§à¦¯à¦¾à¦²à¦¾à¦°à§à¦®",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "à¦…à¦«à¦¿à¦¸ à¦“ à¦¬à¦¾à¦¸à¦¾à¦° à¦•à¦¾à¦œà§‡à¦° à¦°à¦¿à¦®à¦¾à¦‡à¦¨à§à¦¡à¦¾à¦° à¦…à§à¦¯à¦¾à¦²à¦¾à¦°à§à¦®"
                    enableVibration(true)
                    setSound(alarmSound, null)
                }
                nm.createNotificationChannel(ch)
            }
            if (nm.getNotificationChannel(QUIET_CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    QUIET_CHANNEL_ID,
                    "à¦®à¦¸à¦œà¦¿à¦¦ à¦…à¦Ÿà§‹-à¦¸à¦¾à¦‡à¦²à§‡à¦¨à§à¦Ÿ à¦¸à§à¦Ÿà§à¦¯à¦¾à¦Ÿà¦¾à¦¸",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "à¦®à¦¸à¦œà¦¿à¦¦ à¦®à§‹à¦¡ à¦šà¦¾à¦²à§ à¦¬à¦¾ à¦¬à¦¨à§à¦§ à¦¹à¦“à§Ÿà¦¾à¦° à¦¸à§à¦Ÿà§à¦¯à¦¾à¦Ÿà¦¾à¦¸"
                    enableVibration(false)
                    setSound(null, null)
                }
                nm.createNotificationChannel(ch)
            }
        }

        fun showReminderNotification(context: Context, zone: NativeZone, pending: List<NativeTask>) {
            ensureChannels(context)
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPi = PendingIntent.getActivity(
                context,
                zone.id.hashCode() + 1,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val snoozePi = PendingIntent.getBroadcast(
                context,
                zone.id.hashCode() + 2,
                Intent(context, ZoneAlarmReceiver::class.java).apply {
                    action = ACTION_SNOOZE
                    putExtra(EXTRA_ZONE_ID, zone.id)
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val donePi = PendingIntent.getBroadcast(
                context,
                zone.id.hashCode() + 3,
                Intent(context, ZoneAlarmReceiver::class.java).apply {
                    action = ACTION_MARK_ALL_DONE
                    putExtra(EXTRA_ZONE_ID, zone.id)
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val taskLines = pending.joinToString("\n") {
                if (it.quantity > 1) "â€¢ ${it.title} (${it.quantity}à¦Ÿà¦¿)" else "â€¢ ${it.title}"
            }
            val title = "${zone.name}: ${pending.size}à¦Ÿà¦¿ à¦•à¦¾à¦œ à¦¬à¦¾à¦•à¦¿ à¦†à¦›à§‡!"
            val notif = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(pending.first().title)
                .setStyle(NotificationCompat.BigTextStyle().bigText(taskLines))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(openPi)
                .addAction(0, "à¦¸à§à¦¨à§à¦œ à§©à§¦ à¦®à¦¿.", snoozePi)
                .addAction(0, "à¦¸à¦¬ à¦¸à¦®à§à¦ªà¦¨à§à¦¨ âœ“", donePi)
                .build()

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(zone.id.hashCode(), notif)
        }

        fun showQuietStatusNotification(context: Context, id: Int, title: String, body: String) {
            ensureChannels(context)
            val notif = NotificationCompat.Builder(context, QUIET_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setSilent(true)
                .build()
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(id, notif)
        }
    }
}
