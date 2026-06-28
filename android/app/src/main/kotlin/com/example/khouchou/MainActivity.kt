package com.khouchou.khouchou

import android.app.NotificationManager
import android.content.Context
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.khouchou/volume"

    private lateinit var audioManager: AudioManager
    private lateinit var notificationManager: NotificationManager

    // Volumes sauvegardés au moment de getAudioState
    private var savedRingerMode: Int        = -1
    private var savedMusic: Int             = -1
    private var savedRing: Int              = -1
    private var savedNotif: Int             = -1
    private var savedCall: Int              = -1
    private var savedAlarm: Int             = -1
    private var savedInterruptionFilter: Int = -1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                // ── 1. Lire ET sauvegarder l'état actuel ─────────────────────
                "getAudioState" -> {
                    savedRingerMode = audioManager.ringerMode
                    savedMusic  = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                    savedRing   = audioManager.getStreamVolume(AudioManager.STREAM_RING)
                    savedNotif  = audioManager.getStreamVolume(AudioManager.STREAM_NOTIFICATION)
                    savedCall   = audioManager.getStreamVolume(AudioManager.STREAM_VOICE_CALL)
                    savedAlarm  = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)

                    // Sauvegarder aussi le filtre DND actuel
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        savedInterruptionFilter =
                            notificationManager.currentInterruptionFilter
                    }

                    val state = when (savedRingerMode) {
                        AudioManager.RINGER_MODE_SILENT  -> "silent"
                        AudioManager.RINGER_MODE_VIBRATE -> "vibrate"
                        else                             -> "normal"
                    }
                    result.success(state)
                }

                // ── 2. Mettre en silence total ────────────────────────────────
                "setSilentMode" -> {
                    val silent = call.argument<Boolean>("silent") ?: false
                    if (silent) {
                        applySilentMode()
                        result.success("muted")
                    } else {
                        audioManager.ringerMode = AudioManager.RINGER_MODE_NORMAL
                        result.success("unmuted")
                    }
                }

                // ── 3. Restaurer exactement l'état d'avant ────────────────────
                "restoreAudioState" -> {
                    restoreAll()
                    result.success("restored")
                }

                // ── 4. Ouvrir paramètres DND ──────────────────────────────────
                "openDNDSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = android.content.Intent(
                            android.provider.Settings
                                .ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS
                        )
                        startActivity(intent)
                    }
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    // ── Silence total : DND INTERRUPTION_FILTER_NONE ─────────────────────────
    // Tout arrive (appels, notifs, alarmes) mais SANS SON
    private fun applySilentMode() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (notificationManager.isNotificationPolicyAccessGranted) {
                // INTERRUPTION_FILTER_NONE = silence total
                // Appels, notifications, alarmes arrivent mais sans son
                notificationManager.setInterruptionFilter(
                    NotificationManager.INTERRUPTION_FILTER_NONE
                )
            } else {
                // Fallback sans permission DND
                audioManager.ringerMode = AudioManager.RINGER_MODE_VIBRATE
            }
        } else {
            audioManager.ringerMode = AudioManager.RINGER_MODE_SILENT
        }

        // Couper aussi les volumes par sécurité
        audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, 0, 0)
        audioManager.setStreamVolume(AudioManager.STREAM_NOTIFICATION, 0, 0)
        audioManager.setStreamVolume(AudioManager.STREAM_VOICE_CALL, 0, 0)
        try {
            audioManager.setStreamVolume(AudioManager.STREAM_RING, 0, 0)
        } catch (e: SecurityException) {}
        try {
            audioManager.setStreamVolume(AudioManager.STREAM_ALARM, 0, 0)
        } catch (e: SecurityException) {}
    }

    // ── Restaure exactement l'état d'avant ───────────────────────────────────
    private fun restoreAll() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (notificationManager.isNotificationPolicyAccessGranted) {
                // Restaurer le filtre DND exact d'avant
                val filterToRestore = if (savedInterruptionFilter != -1)
                    savedInterruptionFilter
                else
                    NotificationManager.INTERRUPTION_FILTER_ALL
                notificationManager.setInterruptionFilter(filterToRestore)
            }
        }

        // Restaurer le mode sonnerie
        if (savedRingerMode != -1) {
            audioManager.ringerMode = savedRingerMode
        }

        // Restaurer chaque flux avec fallback 50% si valeur = 0
        fun restore(stream: Int, saved: Int) {
            if (saved < 0) return
            val value = if (saved > 0) saved
                        else audioManager.getStreamMaxVolume(stream) / 2
            try {
                audioManager.setStreamVolume(stream, value, 0)
            } catch (e: SecurityException) {}
        }

        restore(AudioManager.STREAM_MUSIC,        savedMusic)
        restore(AudioManager.STREAM_RING,          savedRing)
        restore(AudioManager.STREAM_NOTIFICATION,  savedNotif)
        restore(AudioManager.STREAM_VOICE_CALL,    savedCall)
        restore(AudioManager.STREAM_ALARM,         savedAlarm)

        // Réinitialiser tout
        savedRingerMode         = -1
        savedMusic              = -1
        savedRing               = -1
        savedNotif              = -1
        savedCall               = -1
        savedAlarm              = -1
        savedInterruptionFilter = -1
    }
}