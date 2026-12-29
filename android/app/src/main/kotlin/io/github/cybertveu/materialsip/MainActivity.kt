package io.github.cybertveu.materialsip

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.ToneGenerator
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    companion object {
        private const val REQ_AUDIO_PERMISSION = 4201

        init {
            // Load native PJSIP core via JVM so JNI_OnLoad registers JavaVM* with PJSIP
            // before Dart FFI opens libmaterialsip_core.so.
            try {
                System.loadLibrary("materialsip_core")
            } catch (_: UnsatisfiedLinkError) {
                // Safe fallback when built without native PJSIP libs (Demo mode).
            }
        }
    }

    private val channelName = "com.materialsip/desktop"
    private var toneGenerator: ToneGenerator? = null
    private var toneVolume = -1
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var callAudioActive = false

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
                    "ensureAudioPermission" -> {
                        ensureAudioPermission(result)
                    }
                    "setCallAudioMode" -> {
                        val inCall = call.argument<Boolean>("inCall") ?: false
                        val speakerphone = call.argument<Boolean>("speakerphone") ?: false
                        setCallAudioMode(inCall, speakerphone)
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

    private fun ensureAudioPermission(result: MethodChannel.Result) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQ_AUDIO_PERMISSION)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == REQ_AUDIO_PERMISSION) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun setCallAudioMode(inCall: Boolean, speakerphone: Boolean) {
        val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        callAudioActive = inCall
        try {
            if (inCall) {
                am.mode = AudioManager.MODE_IN_COMMUNICATION
                applySpeakerphoneRouting(am, speakerphone)
            } else {
                clearSpeakerphoneRouting(am)
                am.mode = AudioManager.MODE_NORMAL
            }
        } catch (_: SecurityException) {
            // Safe no-op if OEM policy denies audio routing change.
        } catch (_: RuntimeException) {
            // Safe no-op on broken audio HAL.
        }
    }

    private fun applySpeakerphoneRouting(am: AudioManager, speakerphone: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val devices = am.availableCommunicationDevices
            if (speakerphone) {
                val spk = devices.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
                if (spk != null) {
                    am.setCommunicationDevice(spk)
                }
            } else {
                val preferred = devices.firstOrNull {
                    it.type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                        it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                        it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                        it.type == AudioDeviceInfo.TYPE_USB_HEADSET
                } ?: devices.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_EARPIECE }
                if (preferred != null) {
                    am.setCommunicationDevice(preferred)
                } else {
                    am.clearCommunicationDevice()
                }
            }
        } else {
            @Suppress("DEPRECATION")
            am.isSpeakerphoneOn = speakerphone
        }
    }

    private fun clearSpeakerphoneRouting(am: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            am.clearCommunicationDevice()
        } else {
            @Suppress("DEPRECATION")
            am.isSpeakerphoneOn = false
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
        if (callAudioActive) {
            setCallAudioMode(inCall = false, speakerphone = false)
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = null
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}
