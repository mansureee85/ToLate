package com.tolate.marketplace.tolate.location

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingEvent

class GeofenceBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val event = GeofencingEvent.fromIntent(intent) ?: return
        if (event.hasError()) return
        val transition = event.geofenceTransition
        val triggering = event.triggeringGeofences ?: return

        for (gf in triggering) {
            val zone = LocationZoneStore.getZoneById(context, gf.requestId) ?: continue
            if (!zone.isEnabled) continue

            // Dwell confirmation avoids false triggers when merely passing by on the road!
            if (transition == Geofence.GEOFENCE_TRANSITION_DWELL) {
                handleZoneConfirmedEntry(context, zone)
            } else if (transition == Geofence.GEOFENCE_TRANSITION_EXIT) {
                handleZoneExit(context, zone)
            }
        }
    }

    private fun handleZoneConfirmedEntry(context: Context, zone: NativeZone) {
        LocationZoneStore.setInZone(context, zone.id, true)
        if (zone.type == "mosque") {
            enableMosqueSilent(context, zone)
        } else {
            LocationZoneStore.resetDailyTasksIfNewDay(context, zone.id)
            ZoneAlarmReceiver.fireAndSchedule(context, zone)
        }
    }

    private fun handleZoneExit(context: Context, zone: NativeZone) {
        LocationZoneStore.setInZone(context, zone.id, false)
        if (zone.type == "mosque") {
            restoreRingerAfterMosque(context, zone)
        } else {
            ZoneAlarmReceiver.cancelAlarm(context, zone.id)
        }
    }

    private fun enableMosqueSilent(context: Context, zone: NativeZone) {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!LocationZoneStore.isMosqueSilentActive(context)) {
            LocationZoneStore.saveMosqueSilentState(context, true, audio.ringerMode)
        }
        try {
            if (nm.isNotificationPolicyAccessGranted) {
                audio.ringerMode = AudioManager.RINGER_MODE_SILENT
            } else {
                audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE
            }
            ZoneAlarmReceiver.showQuietStatusNotification(
                context,
                zone.id.hashCode(),
                "à¦®à¦¸à¦œà¦¿à¦¦ à¦®à§‹à¦¡ à¦šà¦¾à¦²à§ â€¢ ${zone.name}",
                "à¦«à§‹à¦¨ à¦…à¦Ÿà§‹à¦®à§‡à¦Ÿà¦¿à¦• à¦¸à¦¾à¦‡à¦²à§‡à¦¨à§à¦Ÿ à¦•à¦°à¦¾ à¦¹à§Ÿà§‡à¦›à§‡à¥¤ à¦¬à§‡à¦° à¦¹à¦²à§‡ à¦†à¦¬à¦¾à¦° à¦¸à§à¦¬à¦¾à¦­à¦¾à¦¬à¦¿à¦• à¦¹à¦¬à§‡à¥¤"
            )
        } catch (_: Exception) {}
    }

    private fun restoreRingerAfterMosque(context: Context, zone: NativeZone) {
        if (!LocationZoneStore.isMosqueSilentActive(context)) return
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val prev = LocationZoneStore.getSavedRingerMode(context)
        try {
            audio.ringerMode = if (prev >= 0) prev else AudioManager.RINGER_MODE_NORMAL
            LocationZoneStore.saveMosqueSilentState(context, false, -1)
            ZoneAlarmReceiver.showQuietStatusNotification(
                context,
                zone.id.hashCode(),
                "à¦®à¦¸à¦œà¦¿à¦¦ à¦®à§‹à¦¡ à¦¬à¦¨à§à¦§ â€¢ ${zone.name}",
                "à¦«à§‹à¦¨à§‡à¦° à¦°à¦¿à¦‚à¦—à¦¾à¦° à¦†à¦¬à¦¾à¦° à¦¸à§à¦¬à¦¾à¦­à¦¾à¦¬à¦¿à¦• à¦•à¦°à¦¾ à¦¹à§Ÿà§‡à¦›à§‡à¥¤"
            )
        } catch (_: Exception) {}
    }
}
