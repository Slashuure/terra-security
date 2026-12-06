package com.example.emergency

import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Two-tone emergency siren and a light repeating vibration, with no audio asset.
 *
 * The siren alternates two built-in `ToneGenerator` tones on `STREAM_ALARM`, so
 * it sounds even when the phone is in silent or vibrate-only mode. The
 * vibration is a short, light buzz (about 400 ms) followed by a 500 ms pause, so
 * it pulses like an incoming call instead of buzzing non-stop.
 *
 * [start] and [stop] are idempotent: the Dart side may call either at any time.
 */
class AlarmSiren(private val context: Context) {

    private var tone: ToneGenerator? = null
    private val handler = Handler(Looper.getMainLooper())
    private var running = false
    private var highTone = false

    /** One siren step: play a tone, then wait for the next step. */
    private val step = object : Runnable {
        override fun run() {
            if (!running) {
                return
            }
            val generator = tone
            if (generator == null) {
                stop()
                return
            }
            val toneType = if (highTone) {
                ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD
            } else {
                ToneGenerator.TONE_CDMA_EMERGENCY_RINGBACK
            }
            highTone = !highTone
            try {
                generator.startTone(toneType, TONE_LENGTH_MS)
            } catch (error: RuntimeException) {
                stop()
                return
            }
            handler.postDelayed(this, TONE_GAP_MS)
        }
    }

    /** True when this device can build a tone generator. */
    fun isAvailable(): Boolean {
        if (tone == null) {
            tone = createToneGenerator()
        }
        return tone != null
    }

    /** Starts the siren and its vibration. Returns false when audio is unusable. */
    fun start(): Boolean {
        if (running) {
            return true
        }
        if (tone == null) {
            tone = createToneGenerator()
        }
        if (tone == null) {
            return false
        }
        running = true
        highTone = false
        startVibration()
        handler.post(step)
        return true
    }

    /** Stops the tone, the vibration and releases the audio resources. */
    fun stop() {
        running = false
        handler.removeCallbacks(step)
        try {
            tone?.stopTone()
        } catch (error: RuntimeException) {
            // The generator may already be released.
        }
        try {
            tone?.release()
        } catch (error: RuntimeException) {
            // Nothing left to release.
        }
        tone = null
        try {
            vibrator()?.cancel()
        } catch (error: RuntimeException) {
            // The device may have no vibrator.
        }
    }

    private fun createToneGenerator(): ToneGenerator? = try {
        ToneGenerator(AudioManager.STREAM_ALARM, VOLUME_PERCENT)
    } catch (error: RuntimeException) {
        null
    }

    @Suppress("DEPRECATION")
    private fun vibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
            (manager as? VibratorManager)?.defaultVibrator
        } else {
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    @Suppress("DEPRECATION")
    private fun startVibration() {
        val device = vibrator() ?: return
        if (!device.hasVibrator()) {
            return
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                // wait 0 ms, buzz 400 ms, rest 500 ms, then repeat from the start
                val effect = VibrationEffect.createWaveform(
                    VIBRATION_TIMINGS,
                    VIBRATION_AMPLITUDES,
                    0
                )
                device.vibrate(effect)
            } else {
                device.vibrate(VIBRATION_TIMINGS, 0)
            }
        } catch (error: RuntimeException) {
            // Vibration is a bonus; the siren still rings without it.
        }
    }

    companion object {
        /** 0-100 of the alarm stream, loud but not clipped on small speakers. */
        private const val VOLUME_PERCENT = 90

        private const val TONE_LENGTH_MS = 550L
        private const val TONE_GAP_MS = 600L

        private val VIBRATION_TIMINGS = longArrayOf(0L, 400L, 500L)

        /** 110/255 is a light buzz, close to a call's vibration. */
        private val VIBRATION_AMPLITUDES = intArrayOf(0, 110, 0)
    }
}
