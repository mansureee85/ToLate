package com.tolate.marketplace.tolate

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.tolate.marketplace.tolate.location.GeofenceManager
import com.tolate.marketplace.tolate.location.LocationZoneStore
import com.tolate.marketplace.tolate.location.SmartReminderWidgetProvider
import com.tolate.marketplace.tolate.location.ZoneAlarmReceiver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val ringerChannel = "com.tolate.marketplace.tolate/ringer"
    private val locationChannel = "com.paribarikkhoroch/smart_location"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, locationChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> result.success(GeofenceManager.getPermissionStatus(this))
                    "requestLocationPermission" -> {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(
                                Manifest.permission.ACCESS_FINE_LOCATION,
                                Manifest.permission.ACCESS_COARSE_LOCATION
                            ),
                            7710
                        )
                        result.success(true)
                    }
                    "requestBackgroundLocation" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
                                7711
                            )
                        }
                        result.success(true)
                    }
                    "openDndSettings" -> {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
                        result.success(true)
                    }
                    "openBatterySettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        } catch (_: Exception) {
                            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        }
                        result.success(true)
                    }
                    "getCurrentLocation" -> {
                        GeofenceManager.getHighAccuracyLocation(this) { loc ->
                            runOnUiThread { result.success(loc) }
                        }
                    }
                    "syncGeofences" -> {
                        GeofenceManager.syncFromStore(this) { ok, msg ->
                            runOnUiThread { result.success(mapOf("ok" to ok, "message" to msg)) }
                        }
                    }
                    "cancelZoneAlarm" -> {
                        val zoneId = call.argument<String>("zoneId")
                        if (zoneId != null) ZoneAlarmReceiver.cancelAlarm(this, zoneId)
                        result.success(true)
                    }
                    "syncTaskAlarms" -> {
                        ZoneAlarmReceiver.syncAllTaskTimeAlarms(this)
                        result.success(true)
                    }
                    "getActiveZoneIds" -> {
                        val hasFine = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
                        var bestLoc: Location? = null
                        if (hasFine) {
                            try {
                                val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
                                for (p in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER, LocationManager.PASSIVE_PROVIDER)) {
                                    val l = try { lm.getLastKnownLocation(p) } catch (_: Exception) { null }
                                    if (l != null && (bestLoc == null || l.time > bestLoc!!.time)) bestLoc = l
                                }
                            } catch (_: Exception) {}
                        }
                        val active = mutableListOf<String>()
                        for (z in LocationZoneStore.loadZones(this)) {
                            if (z.type == "quick" || !z.isEnabled) continue
                            val hasCoords = z.latitude != 0.0 || z.longitude != 0.0
                            if (hasCoords && bestLoc != null) {
                                val dist = FloatArray(1)
                                Location.distanceBetween(bestLoc!!.latitude, bestLoc!!.longitude, z.latitude, z.longitude, dist)
                                val inside = dist[0] <= (z.radiusMeters + 30f)
                                LocationZoneStore.setInZone(this, z.id, inside)
                                if (inside) active.add(z.id)
                            } else if (hasCoords && LocationZoneStore.isInZone(this, z.id)) {
                                active.add(z.id)
                            }
                        }
                        result.success(active)
                    }
                    "scheduleBriefingAlarms" -> {
                        val mH = call.argument<Int>("morningHour") ?: 8
                        val mM = call.argument<Int>("morningMinute") ?: 30
                        val eH = call.argument<Int>("eveningHour") ?: 19
                        val eM = call.argument<Int>("eveningMinute") ?: 30
                        ZoneAlarmReceiver.scheduleDailyBriefing(this, mH, mM, eH, eM)
                        result.success(true)
                    }
                    "refreshHomeWidget" -> {
                        SmartReminderWidgetProvider.refreshAll(this)
                        result.success(true)
                    }
                    "setSilentMode" -> {
                        val silent = call.argument<Boolean>("silent") ?: true
                        result.success(GeofenceManager.setSilentMode(this, silent))
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ringerChannel)
            .setMethodCallHandler { call, result ->
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                val notificationManager =
                    getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

                when (call.method) {
                    "hasDndPermission" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            notificationManager.isNotificationPolicyAccessGranted
                        } else {
                            true
                        }
                        result.success(granted)
                    }
                    "openDndSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                        }
                        result.success(true)
                    }
                    "getRingerMode" -> {
                        val mode = when (audioManager.ringerMode) {
                            AudioManager.RINGER_MODE_SILENT -> "silent"
                            AudioManager.RINGER_MODE_VIBRATE -> "vibrate"
                            else -> "normal"
                        }
                        result.success(mode)
                    }
                    "setRingerMode" -> {
                        val mode = call.argument<String>("mode") ?: "normal"
                        val hasPolicy = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            notificationManager.isNotificationPolicyAccessGranted
                        } else {
                            true
                        }
                        if (!hasPolicy && mode == "silent") {
                            try {
                                audioManager.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                                result.success("vibrate_fallback")
                            } catch (e: Exception) {
                                result.error("DND_REQUIRED", "Do Not Disturb permission required", null)
                            }
                            return@setMethodCallHandler
                        }
                        try {
                            audioManager.ringerMode = when (mode) {
                                "silent" -> AudioManager.RINGER_MODE_SILENT
                                "vibrate" -> AudioManager.RINGER_MODE_VIBRATE
                                else -> AudioManager.RINGER_MODE_NORMAL
                            }
                            result.success(mode)
                        } catch (e: Exception) {
                            result.error("RINGER_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
