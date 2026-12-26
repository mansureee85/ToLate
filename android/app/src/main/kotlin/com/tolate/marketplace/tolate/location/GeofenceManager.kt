package com.tolate.marketplace.tolate.location

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import androidx.core.content.ContextCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource

object GeofenceManager {
    private fun geofencePendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, GeofenceBroadcastReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, 7701, intent, flags)
    }

    fun hasFineLocation(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    fun hasBackgroundLocation(context: Context): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_BACKGROUND_LOCATION) == PackageManager.PERMISSION_GRANTED
        } else true

    fun hasDndAccess(context: Context): Boolean {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.isNotificationPolicyAccessGranted
    }

    fun isBatteryExempt(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    fun getPermissionStatus(context: Context): Map<String, Boolean> = mapOf(
        "fineLocation" to hasFineLocation(context),
        "backgroundLocation" to hasBackgroundLocation(context),
        "dndAccess" to hasDndAccess(context),
        "batteryExempt" to isBatteryExempt(context)
    )

    @SuppressLint("MissingPermission")
    fun getHighAccuracyLocation(
        context: Context,
        onResult: (Map<String, Any>) -> Unit
    ) {
        if (!hasFineLocation(context)) {
            onResult(mapOf("error" to "NO_PERMISSION"))
            return
        }
        val lm = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val gpsOn = lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
        val netOn = lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        if (!gpsOn && !netOn) {
            onResult(mapOf("error" to "GPS_OFF"))
            return
        }

        var delivered = false
        fun deliver(lat: Double, lng: Double, acc: Double) {
            if (delivered) return
            delivered = true
            onResult(mapOf("latitude" to lat, "longitude" to lng, "accuracy" to acc))
        }

        fun fallbackNativeAndActiveUpdate() {
            val client = LocationServices.getFusedLocationProviderClient(context)
            val req = LocationRequest.Builder(Priority.PRIORITY_HIGH_ACCURACY, 1000L)
                .setMinUpdateIntervalMillis(500L)
                .setMaxUpdates(1)
                .setDurationMillis(7000L)
                .build()
            val cb = object : LocationCallback() {
                override fun onLocationResult(res: LocationResult) {
                    client.removeLocationUpdates(this)
                    val l = res.lastLocation
                    if (l != null) {
                        deliver(l.latitude, l.longitude, l.accuracy.toDouble())
                    }
                }
            }
            try {
                client.requestLocationUpdates(req, cb, Looper.getMainLooper())
            } catch (_: Exception) {}

            Handler(Looper.getMainLooper()).postDelayed({
                if (delivered) return@postDelayed
                try { client.removeLocationUpdates(cb) } catch (_: Exception) {}
                val bestLast = listOfNotNull(
                    try { lm.getLastKnownLocation(LocationManager.GPS_PROVIDER) } catch (_: Exception) { null },
                    try { lm.getLastKnownLocation(LocationManager.NETWORK_PROVIDER) } catch (_: Exception) { null }
                ).minByOrNull { it.accuracy }
                if (bestLast != null) {
                    deliver(bestLast.latitude, bestLast.longitude, bestLast.accuracy.toDouble())
                } else {
                    delivered = true
                    onResult(mapOf("error" to "TIMEOUT"))
                }
            }, 7200L)
        }

        val client = LocationServices.getFusedLocationProviderClient(context)
        val cts = CancellationTokenSource()
        client.getCurrentLocation(Priority.PRIORITY_HIGH_ACCURACY, cts.token)
            .addOnSuccessListener { loc ->
                if (loc != null) {
                    deliver(loc.latitude, loc.longitude, loc.accuracy.toDouble())
                } else {
                    fallbackNativeAndActiveUpdate()
                }
            }
            .addOnFailureListener {
                fallbackNativeAndActiveUpdate()
            }
    }

    @SuppressLint("MissingPermission")
    fun syncFromStore(context: Context, onComplete: ((Boolean, String) -> Unit)? = null) {
        val client = LocationServices.getGeofencingClient(context)
        val pi = geofencePendingIntent(context)

        client.removeGeofences(pi).addOnCompleteListener {
            if (!hasFineLocation(context)) {
                onComplete?.invoke(false, "à¦²à§‹à¦•à§‡à¦¶à¦¨ à¦ªà¦¾à¦°à¦®à¦¿à¦¶à¦¨ à¦¦à§‡à¦“à§Ÿà¦¾ à¦¨à§‡à¦‡à¥¤")
                return@addOnCompleteListener
            }
            val zones = LocationZoneStore.loadZones(context).filter {
                it.isEnabled && (it.latitude != 0.0 || it.longitude != 0.0)
            }
            if (zones.isEmpty()) {
                onComplete?.invoke(true, "à¦•à§‹à¦¨à§‹ à¦¸à¦•à§à¦°à¦¿à§Ÿ à¦œà§‹à¦¨ à¦¨à§‡à¦‡à¥¤")
                return@addOnCompleteListener
            }

            val geofences = zones.map { z ->
                Geofence.Builder()
                    .setRequestId(z.id)
                    .setCircularRegion(z.latitude, z.longitude, z.radiusMeters.coerceIn(30f, 1000f))
                    .setExpirationDuration(Geofence.NEVER_EXPIRE)
                    .setTransitionTypes(
                        Geofence.GEOFENCE_TRANSITION_ENTER or
                            Geofence.GEOFENCE_TRANSITION_DWELL or
                            Geofence.GEOFENCE_TRANSITION_EXIT
                    )
                    .setLoiteringDelay((z.dwellSeconds.coerceIn(15, 600)) * 1000)
                    .build()
            }

            val req = GeofencingRequest.Builder()
                .setInitialTrigger(GeofencingRequest.INITIAL_TRIGGER_DWELL)
                .addGeofences(geofences)
                .build()

            client.addGeofences(req, pi)
                .addOnSuccessListener { onComplete?.invoke(true, "${zones.size}à¦Ÿà¦¿ à¦œà§‹à¦¨ à¦¸à¦•à§à¦°à¦¿à§Ÿ à¦•à¦°à¦¾ à¦¹à§Ÿà§‡à¦›à§‡à¥¤") }
                .addOnFailureListener { e -> onComplete?.invoke(false, e.message ?: "Geofence error") }
        }
    }

    fun setSilentMode(context: Context, silent: Boolean): Boolean {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return try {
            if (silent) {
                audio.ringerMode = if (nm.isNotificationPolicyAccessGranted) {
                    AudioManager.RINGER_MODE_SILENT
                } else {
                    AudioManager.RINGER_MODE_VIBRATE
                }
            } else {
                audio.ringerMode = AudioManager.RINGER_MODE_NORMAL
            }
            true
        } catch (_: Exception) {
            false
        }
    }
}
