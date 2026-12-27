package io.github.cybertveu.materialsip

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val channelName = "com.materialsip/desktop"
    private var toneGenerator: ToneGenerator? = null
    private var toneVolume = -1

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playDtmfTone" -> {
                        val digit = call.argument<String>("digit") ?: ""
                        val volume = call.argument<Double>("volume") ?: 0.85
                        playDtmfTone(digit, volume)
                        result.success(null)
                    }
                    "playHangupTone" -> {
                        val volume = call.argument<Double>("volume") ?: 0.85
                        playHangupTone(volume)
                        result.success(null)
                    }
                    "configureWindow",
                    "updateTray",
                    "showIncomingPopup",
                    "hideIncomingPopup",
                    "showMainWindow",
                    "quitApp" -> result.success(null)
                    else -> result.notImplemented()
                }
            }
    }

    private fun playDtmfTone(digit: String, volume: Double) {
        if (digit.isEmpty()) return
        val toneType = when (digit[0]) {
            '0' -> ToneGenerator.TONE_DTMF_0
            '1' -> ToneGenerator.TONE_DTMF_1
            '2' -> ToneGenerator.TONE_DTMF_2
            '3' -> ToneGenerator.TONE_DTMF_3
            '4' -> ToneGenerator.TONE_DTMF_4
            '5' -> ToneGenerator.TONE_DTMF_5
            '6' -> ToneGenerator.TONE_DTMF_6
            '7' -> ToneGenerator.TONE_DTMF_7
            '8' -> ToneGenerator.TONE_DTMF_8
            '9' -> ToneGenerator.TONE_DTMF_9
            '*' -> ToneGenerator.TONE_DTMF_S
            '#' -> ToneGenerator.TONE_DTMF_P
            else -> return
        }
        val volInt = (volume.coerceIn(0.0, 1.0) * 100.0).toInt()
        try {
            if (toneGenerator == null || toneVolume != volInt) {
                toneGenerator?.release()
                toneGenerator = ToneGenerator(AudioManager.STREAM_DTMF, volInt)
                toneVolume = volInt
            }
            toneGenerator?.startTone(toneType, 110)
        } catch (_: RuntimeException) {
            // Safe no-op if audio service rejects tone allocation.
        }
    }

    private fun playHangupTone(volume: Double) {
        // Matches MicroSIP's 1200 Hz, 200 ms hangup beep with smooth fade-in/out.
        val sampleRate = 16000
        val durationMs = 200
        val numSamples = (sampleRate * durationMs) / 1000
        val fadeSamples = (sampleRate * 8) / 1000
        val amp = volume.coerceIn(0.0, 1.0) * 0.16 * 32767.0
        val samples = ShortArray(numSamples)
        for (i in 0 until numSamples) {
            val env = when {
                i < fadeSamples -> i.toDouble() / fadeSamples.toDouble()
                i > numSamples - fadeSamples -> (numSamples - i).toDouble() / fadeSamples.toDouble()
                else -> 1.0
            }
            val t = i.toDouble() / sampleRate.toDouble()
            samples[i] = (sin(2.0 * PI * 1200.0 * t) * amp * env).toInt().toShort()
        }
        Thread {
            try {
                val track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION_SIGNALLING)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(sampleRate)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(samples.size * 2)
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .build()
                track.write(samples, 0, samples.size)
                track.play()
                Thread.sleep((durationMs + 60).toLong())
                track.stop()
                track.release()
            } catch (_: Throwable) {
                // Ignore playback errors on locked audio hardware.
            }
        }.start()
    }

    override fun onDestroy() {
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}
