package com.tolate.marketplace.tolate.location

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class NativeZone(
    val id: String,
    val name: String,
    val type: String, // office | home | mosque
    val latitude: Double,
    val longitude: Double,
    val radiusMeters: Float,
    val dwellSeconds: Int,
    val alarmIntervalMinutes: Int,
    val isEnabled: Boolean
)

data class NativeTask(
    val id: String,
    val zoneId: String,
    val title: String,
    val quantity: Int,
    val priority: String = "normal", // urgent | important | normal
    val customIntervalMinutes: Int? = null,
    val repeatType: String = "once", // once | daily | weekly | monthly | yearly
    val repeatDayOfMonth: Int? = null,
    val isDailyRepeat: Boolean = false,
    val isCompleted: Boolean = false,
    val scheduledDateIso: String? = null,
    val scheduledTime: String? = null,
    val scheduledTimes: List<String> = emptyList(),
    val timeWindowStart: String? = null,
    val timeWindowEnd: String? = null,
    val snoozedUntilIso: String? = null,
    val reminderCount: Int = 0,
    val handoverTo: String? = null
) {
    val isHandedOver: Boolean get() = !handoverTo.isNullOrBlank()
    val isEscalated: Boolean get() = !isCompleted && !isHandedOver && reminderCount >= 2
    val hasTimeWindow: Boolean get() = !timeWindowStart.isNullOrBlank() && !timeWindowEnd.isNullOrBlank()
    val allClockTimes: List<String>
        get() = when {
            scheduledTimes.isNotEmpty() -> scheduledTimes
            !scheduledTime.isNullOrBlank() -> listOf(scheduledTime)
            else -> emptyList()
        }

    fun effectiveIntervalMinutes(zoneDefault: Int): Int {
        if (customIntervalMinutes != null && customIntervalMinutes > 0) return customIntervalMinutes
        return when {
            priority == "urgent" || isEscalated -> 15
            priority == "important" -> 30
            else -> zoneDefault.coerceAtLeast(15)
        }
    }

    fun isWithinTimeWindowNow(): Boolean {
        if (!hasTimeWindow) return true
        fun toMins(s: String): Int? {
            val p = s.split(":")
            if (p.size < 2) return null
            val h = p[0].toIntOrNull() ?: return null
            val m = p[1].toIntOrNull() ?: return null
            return h * 60 + m
        }
        val start = toMins(timeWindowStart!!) ?: return true
        val end = toMins(timeWindowEnd!!) ?: return true
        val cal = java.util.Calendar.getInstance()
        val now = cal.get(java.util.Calendar.HOUR_OF_DAY) * 60 + cal.get(java.util.Calendar.MINUTE)
        return if (start <= end) now in start..end else (now >= start || now <= end)
    }
}

object LocationZoneStore {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val NATIVE_PREFS = "SmartLocationNativeState"
    private const val KEY_ZONES = "flutter.smart_location_zones_v1"
    private const val KEY_TASKS = "flutter.smart_location_tasks_v1"

    fun loadZones(context: Context): List<NativeZone> {
        val raw = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString(KEY_ZONES, null) ?: return emptyList()
        val list = mutableListOf<NativeZone>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                list.add(
                    NativeZone(
                        id = o.optString("id"),
                        name = o.optString("name"),
                        type = o.optString("type", "office"),
                        latitude = o.optDouble("latitude", 0.0),
                        longitude = o.optDouble("longitude", 0.0),
                        radiusMeters = o.optDouble("radiusMeters", 75.0).toFloat(),
                        dwellSeconds = o.optInt("dwellSeconds", 120),
                        alarmIntervalMinutes = o.optInt("alarmIntervalMinutes", 60),
                        isEnabled = o.optBoolean("isEnabled", true)
                    )
                )
            }
        } catch (_: Exception) {}
        return list
    }

    fun getZoneById(context: Context, zoneId: String): NativeZone? =
        loadZones(context).firstOrNull { it.id == zoneId }

    fun loadAllTasks(context: Context): List<NativeTask> {
        val raw = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString(KEY_TASKS, null) ?: return emptyList()
        val list = mutableListOf<NativeTask>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val sd = o.optString("scheduledDateIso", "").takeIf { it.isNotBlank() && it != "null" }
                val st = o.optString("scheduledTime", "").takeIf { it.isNotBlank() && it != "null" }
                val sn = o.optString("snoozedUntilIso", "").takeIf { it.isNotBlank() && it != "null" }
                val ho = o.optString("handoverTo", "").takeIf { it.isNotBlank() && it != "null" }
                val ws = o.optString("timeWindowStart", "").takeIf { it.isNotBlank() && it != "null" }
                val we = o.optString("timeWindowEnd", "").takeIf { it.isNotBlank() && it != "null" }
                val dom = if (o.has("repeatDayOfMonth") && !o.isNull("repeatDayOfMonth")) o.optInt("repeatDayOfMonth") else null
                val ci = if (o.has("customIntervalMinutes") && !o.isNull("customIntervalMinutes")) o.optInt("customIntervalMinutes") else null
                val timesList = mutableListOf<String>()
                val rawTimes = o.optJSONArray("scheduledTimes")
                if (rawTimes != null) {
                    for (j in 0 until rawTimes.length()) {
                        val s = rawTimes.optString(j, "")
                        if (s.contains(":")) timesList.add(s)
                    }
                }
                if (timesList.isEmpty() && !st.isNullOrBlank()) timesList.add(st)
                list.add(
                    NativeTask(
                        id = o.optString("id"),
                        zoneId = o.optString("zoneId"),
                        title = o.optString("title"),
                        quantity = o.optInt("quantity", 1),
                        priority = o.optString("priority", "normal"),
                        customIntervalMinutes = ci,
                        repeatType = o.optString("repeatType", if (o.optBoolean("isDailyRepeat", false)) "daily" else "once"),
                        repeatDayOfMonth = dom,
                        isDailyRepeat = o.optBoolean("isDailyRepeat", false) || o.optString("repeatType") == "daily",
                        isCompleted = o.optBoolean("isCompleted", false),
                        scheduledDateIso = sd,
                        scheduledTime = st,
                        scheduledTimes = timesList,
                        timeWindowStart = ws,
                        timeWindowEnd = we,
                        snoozedUntilIso = sn,
                        reminderCount = o.optInt("reminderCount", 0),
                        handoverTo = ho
                    )
                )
            }
        } catch (_: Exception) {}
        return list
    }

    fun loadPendingTasks(context: Context, zoneId: String): List<NativeTask> {
        val nowMs = System.currentTimeMillis()
        return loadAllTasks(context).filter { t ->
            if (t.zoneId != zoneId || t.isCompleted || t.isHandedOver) return@filter false
            if (!t.snoozedUntilIso.isNullOrBlank()) {
                val snoozeMs = parseIsoMillis(t.snoozedUntilIso)
                if (snoozeMs != null && snoozeMs > nowMs) return@filter false
            }
            if (!t.isWithinTimeWindowNow()) return@filter false
            true
        }
    }

    fun parseIsoMillis(iso: String): Long? {
        val formats = listOf("yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd'T'HH:mm:ss")
        for (fmt in formats) {
            try {
                val d = SimpleDateFormat(fmt, Locale.US).parse(iso.take(23))
                if (d != null) return d.time
            } catch (_: Exception) {}
        }
        return null
    }

    fun incrementReminderCount(context: Context, taskIds: Set<String>) {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_TASKS, null) ?: return
        try {
            val arr = JSONArray(raw)
            var changed = false
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                if (taskIds.contains(o.optString("id"))) {
                    o.put("reminderCount", o.optInt("reminderCount", 0) + 1)
                    changed = true
                }
            }
            if (changed) prefs.edit().putString(KEY_TASKS, arr.toString()).apply()
        } catch (_: Exception) {}
    }

    fun completeSingleTask(context: Context, taskId: String) {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_TASKS, null) ?: return
        val nowIso = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US).format(Date())
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                if (o.optString("id") == taskId) {
                    o.put("isCompleted", true)
                    o.put("completedDateIso", nowIso)
                }
            }
            prefs.edit().putString(KEY_TASKS, arr.toString()).apply()
        } catch (_: Exception) {}
    }

    fun resetDailyTasksIfNewDay(context: Context, zoneId: String) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val key = "last_daily_reset_$zoneId"
        if (nativePrefs.getString(key, "") == today) return

        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_TASKS, null) ?: return
        try {
            val arr = JSONArray(raw)
            var changed = false
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val isDaily = o.optBoolean("isDailyRepeat", false) || o.optString("repeatType") == "daily"
                if (o.optString("zoneId") == zoneId && isDaily && o.optBoolean("isCompleted", false)) {
                    o.put("isCompleted", false)
                    o.put("reminderCount", 0)
                    o.put("completedDateIso", JSONObject.NULL)
                    changed = true
                }
            }
            if (changed) prefs.edit().putString(KEY_TASKS, arr.toString()).apply()
            nativePrefs.edit().putString(key, today).apply()
        } catch (_: Exception) {}
    }

    fun markAllZoneTasksDone(context: Context, zoneId: String) {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_TASKS, null) ?: return
        val nowIso = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US).format(Date())
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                if (o.optString("zoneId") == zoneId && !o.optBoolean("isCompleted", false)) {
                    o.put("isCompleted", true)
                    o.put("completedDateIso", nowIso)
                }
            }
            prefs.edit().putString(KEY_TASKS, arr.toString()).apply()
        } catch (_: Exception) {}
    }

    fun setInZone(context: Context, zoneId: String, inside: Boolean) {
        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean("in_zone_$zoneId", inside).apply()
    }

    fun isInZone(context: Context, zoneId: String): Boolean =
        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
            .getBoolean("in_zone_$zoneId", false)

    fun saveMosqueSilentState(context: Context, active: Boolean, previousRingerMode: Int) {
        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
            .edit()
            .putBoolean("mosque_silent_active", active)
            .putInt("saved_ringer_mode", previousRingerMode)
            .apply()
    }

    fun isMosqueSilentActive(context: Context): Boolean =
        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
            .getBoolean("mosque_silent_active", false)

    fun getSavedRingerMode(context: Context): Int =
        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
            .getInt("saved_ringer_mode", -1)
}
