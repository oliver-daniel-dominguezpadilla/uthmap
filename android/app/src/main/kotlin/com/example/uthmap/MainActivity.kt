package com.example.uthmap

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pulse" -> result.success(
                        pulse(
                            usage = call.argument<String>("usage"),
                            durationMs = call.argument<Int>("durationMs"),
                            amplitude = call.argument<Int>("amplitude"),
                        ),
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun pulse(usage: String?, durationMs: Int?, amplitude: Int?): Boolean {
        if (durationMs == null || durationMs <= 0) {
            return false
        }
        val amplitudeValue = (amplitude ?: 255).coerceIn(1, 255)
        val usageValue = when (usage) {
            "touch" -> AudioAttributes.USAGE_ASSISTANCE_SONIFICATION
            "alarm" -> AudioAttributes.USAGE_ALARM
            else -> AudioAttributes.USAGE_NOTIFICATION
        }
        val vibrator = vibrator() ?: return false
        if (!vibrator.hasVibrator()) {
            return false
        }
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attributes = AudioAttributes.Builder()
                    .setUsage(usageValue)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val effect = VibrationEffect.createOneShot(durationMs.toLong(), amplitudeValue)
                vibrator.vibrate(effect, attributes)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs.toLong())
            }
            true
        } catch (e: SecurityException) {
            false
        }
    }

    private fun vibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private companion object {
        const val CHANNEL = "uthmap/haptics"
    }
}
