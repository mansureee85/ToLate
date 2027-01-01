package com.tolate.marketplace.tolate

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.speech.tts.TextToSpeech
import java.util.Locale
import kotlin.math.sqrt
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.tolate.marketplace.tolate.location.GeofenceManager
import com.tolate.marketplace.tolate.location.LocationZoneStore
import com.tolate.marketplace.tolate.location.SmartReminderWidgetProvider
import com.tolate.marketplace.tolate.location.ZoneAlarmReceiver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val ringerChannel = "com.tolate.marketplace.tolate/ringer"
    private val locationChannel = "com.paribarikkhoroch/smart_location"
    private val indoorNavChannel = "com.tolate.marketplace.tolate/indoor_nav"
    private val indoorStepsChannel = "com.tolate.marketplace.tolate/indoor_steps"
    private val indoorHeadingChannel = "com.tolate.marketplace.tolate/indoor_heading"

    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingSpeech: String? = null
    private var sensorManager: SensorManager? = null
    private var stepListener: SensorEventListener? = null
    private var headingListener: SensorEventListener? = null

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

        // Native Bangla Text-to-Speech (bn-BD) for Hospital Turn-by-Turn Audio Guide
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, indoorNavChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        val text = call.argument<String>("text") ?: ""
                        if (text.isBlank()) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        if (tts == null) {
                            pendingSpeech = text
                            tts = TextToSpeech(this) { status ->
                                if (status == TextToSpeech.SUCCESS) {
                                    ttsReady = true
                                    val bnBd = Locale("bn", "BD")
                                    val res = tts?.setLanguage(bnBd)
                                    if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                                        tts?.setLanguage(Locale("bn", "IN"))
                                    }
                                    tts?.setSpeechRate(0.95f)
                                    pendingSpeech?.let { msg ->
                                        tts?.speak(msg, TextToSpeech.QUEUE_FLUSH, null, "tolate_nav")
                                        pendingSpeech = null
                                    }
                                }
                            }
                        } else if (ttsReady) {
                            tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "tolate_nav")
                        } else {
                            pendingSpeech = text
                        }
                        result.success(true)
                    }
                    "stopSpeak" -> {
                        pendingSpeech = null
                        tts?.stop()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // Native Real-Time Walking Step Detector (hardware Step Detector + Accelerometer fallback)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, indoorStepsChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    val sm = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
                    sensorManager = sm
                    val stepSensor = sm.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
                    val accelSensor = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                    var lastStepMs = 0L

                    val listener = object : SensorEventListener {
                        override fun onSensorChanged(event: SensorEvent?) {
                            if (event == null) return
                            val now = System.currentTimeMillis()
                            if (event.sensor.type == Sensor.TYPE_STEP_DETECTOR) {
                                if (now - lastStepMs > 300) {
                                    lastStepMs = now
                                    runOnUiThread { events?.success(1) }
                                }
                            } else if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
                                val x = event.values[0]
                                val y = event.values[1]
                                val z = event.values[2]
                                val mag = sqrt((x * x + y * y + z * z).toDouble())
                                // Strict threshold (13.8 m/s^2) so holding phone still never triggers false steps
                                if (mag > 13.8 && (now - lastStepMs) > 520) {
                                    lastStepMs = now
                                    runOnUiThread { events?.success(1) }
                                }
                            }
                        }

                        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                    }
                    stepListener = listener
                    if (stepSensor != null) {
                        sm.registerListener(listener, stepSensor, SensorManager.SENSOR_DELAY_UI)
                    } else if (accelSensor != null) {
                        sm.registerListener(listener, accelSensor, SensorManager.SENSOR_DELAY_UI)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    stepListener?.let { sensorManager?.unregisterListener(it) }
                    stepListener = null
                }
            })

        // Native Live Compass Heading (0..360 deg) for Google-Maps-style Blue Dot Cone
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, indoorHeadingChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    val sm = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
                    sensorManager = sm
                    val rotSensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: return
                    var lastEmitMs = 0L
                    val rotMatrix = FloatArray(9)
                    val orientation = FloatArray(3)

                    val listener = object : SensorEventListener {
                        override fun onSensorChanged(event: SensorEvent?) {
                            if (event == null) return
                            val now = System.currentTimeMillis()
                            if (now - lastEmitMs < 120) return
                            lastEmitMs = now
                            SensorManager.getRotationMatrixFromVector(rotMatrix, event.values)
                            SensorManager.getOrientation(rotMatrix, orientation)
                            val deg = ((Math.toDegrees(orientation[0].toDouble()) + 360.0) % 360.0)
                            runOnUiThread { events?.success(deg) }
                        }

                        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                    }
                    headingListener = listener
                    sm.registerListener(listener, rotSensor, SensorManager.SENSOR_DELAY_UI)
                }

                override fun onCancel(arguments: Any?) {
                    headingListener?.let { sensorManager?.unregisterListener(it) }
                    headingListener = null
                }
            })
    }

    override fun onDestroy() {
        stepListener?.let { sensorManager?.unregisterListener(it) }
        stepListener = null
        headingListener?.let { sensorManager?.unregisterListener(it) }
        headingListener = null
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
