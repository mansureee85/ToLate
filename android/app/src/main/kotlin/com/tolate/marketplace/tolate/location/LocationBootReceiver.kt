package com.tolate.marketplace.tolate.location

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class LocationBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            GeofenceManager.syncFromStore(context)
            ZoneAlarmReceiver.syncAllTaskTimeAlarms(context)
        }
    }
}
