package com.tolate.marketplace.tolate

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val ringerChannel = "com.tolate.marketplace.tolate/ringer"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
                            // Fallback to vibrate if DND permission isn't granted yet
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
