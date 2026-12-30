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
import java.util.Calendar

class ZoneAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_MORNING_BRIEFING -> {
                val all = LocationZoneStore.loadAllTasks(context).filter { !it.isCompleted && !it.isHandedOver }
                if (all.isNotEmpty()) {
                    val officeCount = all.count { it.zoneId.startsWith("office") }
                    val homeCount = all.count { it.zoneId.startsWith("home") }
                    showBriefingNotification(
                        context,
                        9901,
                        "সকালের স্মার্ট ব্রিফিং ☀️",
                        "আজ মোট ${all.size}টি কাজ বাকি (অফিস: $officeCount, বাসা: $homeCount)।"
                    )
                }
                scheduleDailyBriefing(context, 8, 30, 19, 30)
                return
            }
            ACTION_EOD_REPORT -> {
                val all = LocationZoneStore.loadAllTasks(context)
                val done = all.count { it.isCompleted }
                val pending = all.count { !it.isCompleted && !it.isHandedOver }
                if (all.isNotEmpty()) {
                    showBriefingNotification(
                        context,
                        9902,
                        "দিনের শেষ রিপোর্ট 🌙",
                        "সম্পন্ন: ${done}টি • বাকি: ${pending}টি। অ্যাপে বিস্তারিত দেখুন।"
                    )
                }
                scheduleDailyBriefing(context, 8, 30, 19, 30)
                return
            }
            ACTION_TASK_TIME_ALARM -> {
                val taskId = intent.getStringExtra(EXTRA_TASK_ID) ?: return
                val clockIdx = intent.getIntExtra(EXTRA_CLOCK_INDEX, 0)
                val task = LocationZoneStore.loadAllTasks(context).firstOrNull { it.id == taskId } ?: return
                if (task.isCompleted || task.isHandedOver) return
                val zone = LocationZoneStore.getZoneById(context, task.zoneId) ?: return
                if (!zone.isEnabled) return
                val isQuick = zone.type == "quick"
                val hasLoc = !isQuick && (zone.latitude != 0.0 || zone.longitude != 0.0)
                val shouldRing = isQuick || !hasLoc || LocationZoneStore.isInZone(context, zone.id)
                if (shouldRing) {
                    LocationZoneStore.incrementReminderCount(context, setOf(task.id))
                    showReminderNotification(context, zone, listOf(task))
                    if (isQuick || task.hasTimeWindow) {
                        scheduleNextAlarm(context, zone.id, task.effectiveIntervalMinutes(zone.alarmIntervalMinutes))
                    }
                }
                if (task.repeatType != "once") {
                    val clocks = if (task.hasTimeWindow) listOf(task.timeWindowStart!!) else task.allClockTimes
                    val timeStr = clocks.getOrNull(clockIdx)
                    if (!timeStr.isNullOrBlank()) {
                        scheduleClockAlarm(context, task, timeStr, clockIdx, forceNextCycle = true)
                    }
                }
                return
            }
        }

        val zoneId = intent.getStringExtra(EXTRA_ZONE_ID) ?: return
        when (intent.action) {
            ACTION_SNOOZE -> {
                cancelNotification(context, zoneId)
                scheduleNextAlarm(context, zoneId, 30)
            }
            ACTION_MARK_ALL_DONE -> {
                LocationZoneStore.markAllZoneTasksDone(context, zoneId)
                cancelAlarm(context, zoneId)
                cancelNotification(context, zoneId)
                SmartReminderWidgetProvider.refreshAll(context)
            }
            else -> {
                val zone = LocationZoneStore.getZoneById(context, zoneId) ?: return
                val isQuick = zone.type == "quick"
                if (!zone.isEnabled || (!isQuick && !LocationZoneStore.isInZone(context, zoneId))) {
                    cancelAlarm(context, zoneId)
                    return
                }
                val pending = LocationZoneStore.loadPendingTasks(context, zoneId)
                if (pending.isEmpty()) {
                    cancelAlarm(context, zoneId)
                    return
                }
                LocationZoneStore.incrementReminderCount(context, pending.map { it.id }.toSet())
                showReminderNotification(context, zone, pending)
                val minInterval = pending.minOf { it.effectiveIntervalMinutes(zone.alarmIntervalMinutes) }
                scheduleNextAlarm(context, zoneId, minInterval)
            }
        }
    }

    companion object {
        const val ACTION_ZONE_ALARM = "com.tolate.marketplace.tolate.ACTION_ZONE_ALARM"
        const val ACTION_TASK_TIME_ALARM = "com.tolate.marketplace.tolate.ACTION_TASK_TIME_ALARM"
        const val ACTION_MORNING_BRIEFING = "com.tolate.marketplace.tolate.ACTION_MORNING_BRIEFING"
        const val ACTION_EOD_REPORT = "com.tolate.marketplace.tolate.ACTION_EOD_REPORT"
        const val ACTION_SNOOZE = "com.tolate.marketplace.tolate.ACTION_ZONE_SNOOZE"
        const val ACTION_MARK_ALL_DONE = "com.tolate.marketplace.tolate.ACTION_ZONE_DONE"
        const val EXTRA_ZONE_ID = "zone_id"
        const val EXTRA_TASK_ID = "task_id"
        const val EXTRA_CLOCK_INDEX = "clock_index"
        private const val ALARM_CHANNEL_ID = "smart_location_alarm_v1"
        private const val QUIET_CHANNEL_ID = "smart_location_quiet_v1"

        fun fireAndSchedule(context: Context, zone: NativeZone) {
            val pending = LocationZoneStore.loadPendingTasks(context, zone.id)
            if (pending.isEmpty()) {
                cancelAlarm(context, zone.id)
                return
            }
            LocationZoneStore.incrementReminderCount(context, pending.map { it.id }.toSet())
            showReminderNotification(context, zone, pending)
            val minInterval = pending.minOf { it.effectiveIntervalMinutes(zone.alarmIntervalMinutes) }
            scheduleNextAlarm(context, zone.id, minInterval)
        }

        fun syncAllTaskTimeAlarms(context: Context) {
            val all = LocationZoneStore.loadAllTasks(context)
            for (t in all) {
                cancelTaskAlarm(context, t.id)
                if (t.isCompleted || t.isHandedOver) continue
                val clocks = if (t.hasTimeWindow) listOf(t.timeWindowStart!!) else t.allClockTimes
                clocks.forEachIndexed { idx, timeStr ->
                    scheduleClockAlarm(context, t, timeStr, idx, forceNextCycle = false)
                }
            }
        }

        fun scheduleClockAlarm(context: Context, task: NativeTask, timeStr: String, clockIdx: Int, forceNextCycle: Boolean) {
            val parts = timeStr.split(":")
            if (parts.size < 2) return
            val hour = parts[0].toIntOrNull() ?: return
            val minute = parts[1].toIntOrNull() ?: return

            val cal = Calendar.getInstance()
            val nowMs = cal.timeInMillis
            if (!task.scheduledDateIso.isNullOrBlank()) {
                val dp = task.scheduledDateIso.split("-")
                if (dp.size == 3) {
                    cal.set(Calendar.YEAR, dp[0].toIntOrNull() ?: cal.get(Calendar.YEAR))
                    cal.set(Calendar.MONTH, (dp[1].toIntOrNull() ?: 1) - 1)
                    cal.set(Calendar.DAY_OF_MONTH, dp[2].toIntOrNull() ?: cal.get(Calendar.DAY_OF_MONTH))
                }
            } else if (task.repeatType == "monthly" && task.repeatDayOfMonth != null) {
                cal.set(Calendar.DAY_OF_MONTH, task.repeatDayOfMonth.coerceIn(1, 28))
            }
            cal.set(Calendar.HOUR_OF_DAY, hour)
            cal.set(Calendar.MINUTE, minute)
            cal.set(Calendar.SECOND, 0)
            cal.set(Calendar.MILLISECOND, 0)

            if (forceNextCycle || cal.timeInMillis <= nowMs) {
                when (task.repeatType) {
                    "daily" -> while (cal.timeInMillis <= nowMs || forceNextCycle) {
                        cal.add(Calendar.DAY_OF_MONTH, 1)
                        if (forceNextCycle) break
                    }
                    "weekly" -> while (cal.timeInMillis <= nowMs || forceNextCycle) {
                        cal.add(Calendar.DAY_OF_MONTH, 7)
                        if (forceNextCycle) break
                    }
                    "monthly" -> while (cal.timeInMillis <= nowMs || forceNextCycle) {
                        cal.add(Calendar.MONTH, 1)
                        if (forceNextCycle) break
                    }
                    "yearly" -> while (cal.timeInMillis <= nowMs || forceNextCycle) {
                        cal.add(Calendar.YEAR, 1)
                        if (forceNextCycle) break
                    }
                    else -> if (cal.timeInMillis <= nowMs) return
                }
            }
            scheduleExact(context, cal.timeInMillis, taskAlarmPendingIntent(context, task.id, task.zoneId, clockIdx))
        }

        fun scheduleDailyBriefing(context: Context, mHour: Int, mMin: Int, eHour: Int, eMin: Int) {
            fun nextAt(h: Int, m: Int): Long {
                val cal = Calendar.getInstance().apply {
                    set(Calendar.HOUR_OF_DAY, h)
                    set(Calendar.MINUTE, m)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }
                if (cal.timeInMillis <= System.currentTimeMillis()) cal.add(Calendar.DAY_OF_MONTH, 1)
                return cal.timeInMillis
            }
            val mPi = PendingIntent.getBroadcast(
                context, 9901,
                Intent(context, ZoneAlarmReceiver::class.java).apply { action = ACTION_MORNING_BRIEFING },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val ePi = PendingIntent.getBroadcast(
                context, 9902,
                Intent(context, ZoneAlarmReceiver::class.java).apply { action = ACTION_EOD_REPORT },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            scheduleExact(context, nextAt(mHour, mMin), mPi)
            scheduleExact(context, nextAt(eHour, eMin), ePi)
        }

        private fun scheduleExact(context: Context, triggerAt: Long, pi: PendingIntent) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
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

        fun cancelTaskAlarm(context: Context, taskId: String) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (idx in 0 until 8) {
                alarmManager.cancel(taskAlarmPendingIntent(context, taskId, "", idx))
            }
        }

        private fun taskAlarmPendingIntent(context: Context, taskId: String, zoneId: String, clockIdx: Int = 0): PendingIntent {
            val intent = Intent(context, ZoneAlarmReceiver::class.java).apply {
                action = ACTION_TASK_TIME_ALARM
                putExtra(EXTRA_TASK_ID, taskId)
                putExtra(EXTRA_ZONE_ID, zoneId)
                putExtra(EXTRA_CLOCK_INDEX, clockIdx)
            }
            return PendingIntent.getBroadcast(
                context, ("task_${taskId}_$clockIdx").hashCode(), intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun scheduleNextAlarm(context: Context, zoneId: String, delayMinutes: Int) {
            scheduleExact(context, System.currentTimeMillis() + (delayMinutes * 60_000L), alarmPendingIntent(context, zoneId))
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
                context, zoneId.hashCode(), intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(ALARM_CHANNEL_ID) == null) {
                val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                val ch = NotificationChannel(ALARM_CHANNEL_ID, "লোকেশন রিমাইন্ডার অ্যালার্ম", NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "অফিস ও বাসার কাজের রিমাইন্ডার অ্যালার্ম"
                    enableVibration(true)
                    setSound(alarmSound, null)
                }
                nm.createNotificationChannel(ch)
            }
            if (nm.getNotificationChannel(QUIET_CHANNEL_ID) == null) {
                val ch = NotificationChannel(QUIET_CHANNEL_ID, "মসজিদ অটো-সাইলেন্ট স্ট্যাটাস", NotificationManager.IMPORTANCE_LOW).apply {
                    enableVibration(false)
                    setSound(null, null)
                }
                nm.createNotificationChannel(ch)
            }
        }

        fun showReminderNotification(context: Context, zone: NativeZone, pending: List<NativeTask>) {
            ensureChannels(context)
            val openPi = PendingIntent.getActivity(
                context, zone.id.hashCode() + 1,
                Intent(context, MainActivity::class.java).apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val snoozePi = PendingIntent.getBroadcast(
                context, zone.id.hashCode() + 2,
                Intent(context, ZoneAlarmReceiver::class.java).apply { action = ACTION_SNOOZE; putExtra(EXTRA_ZONE_ID, zone.id) },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val donePi = PendingIntent.getBroadcast(
                context, zone.id.hashCode() + 3,
                Intent(context, ZoneAlarmReceiver::class.java).apply { action = ACTION_MARK_ALL_DONE; putExtra(EXTRA_ZONE_ID, zone.id) },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val hasUrgent = pending.any { it.priority == "urgent" || it.isEscalated }
            val prefix = if (hasUrgent) "🚨 জরুরি • " else ""
            val taskLines = pending.joinToString("\n") {
                val qty = if (it.quantity > 1) " (${it.quantity}টি)" else ""
                "• ${it.title}$qty"
            }
            val notif = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("$prefix${zone.name}: ${pending.size}টি কাজ বাকি!")
                .setContentText(pending.first().title)
                .setStyle(NotificationCompat.BigTextStyle().bigText(taskLines))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVibrate(longArrayOf(0, 500, 250, 500, 250, 500))
                .setAutoCancel(true)
                .setContentIntent(openPi)
                .addAction(0, "স্নুজ ৩০ মি.", snoozePi)
                .addAction(0, "সব সম্পন্ন ✓", donePi)
                .build()
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(zone.id.hashCode(), notif)
        }

        fun showBriefingNotification(context: Context, id: Int, title: String, body: String) {
            ensureChannels(context)
            val openPi = PendingIntent.getActivity(
                context, id,
                Intent(context, MainActivity::class.java).apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val notif = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .setContentIntent(openPi)
                .build()
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(id, notif)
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
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(id, notif)
        }
    }
}
