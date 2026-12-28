package com.example.personal_phone_app

import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.usage.UsageStatsManager
import android.app.usage.UsageEvents
import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.Base64
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.os.Process
import android.Manifest
import android.content.pm.PackageManager
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.os.Bundle
import java.util.Calendar
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.BufferedInputStream
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.CipherInputStream
import javax.crypto.CipherOutputStream
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channel = "personal_phone_app/usage_stats"
    private val voiceChannel = "personal_phone_app/voice_journal"
    private var recorder: MediaRecorder? = null
    private var player: MediaPlayer? = null
    private var recognizer: SpeechRecognizer? = null
    private var pendingMicResult: MethodChannel.Result? = null
    private var currentRecordingPath: String? = null
    private var recordingPaused = false
    private var methodEngine: FlutterEngine? = null
    private var decryptedPlaybackFile: java.io.File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodEngine = flutterEngine
        cacheDir.listFiles()?.filter { it.name.startsWith("voice_play_") }?.forEach { it.delete() }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasUsageAccess" -> result.success(hasUsageAccess())
                "getPermissionStatuses" -> result.success(mapOf(
                    "microphone" to (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED),
                    "usageAccess" to hasUsageAccess(),
                    "notifications" to notificationsAllowed(),
                ))
                "openUsageAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }
                "openMicrophoneSettings", "openNotificationSettings" -> {
                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = android.net.Uri.parse("package:$packageName")
                    })
                    result.success(null)
                }
                "getDailyUsage" -> {
                    if (!hasUsageAccess()) { result.error("permission", "Usage Access is not granted", null); return@setMethodCallHandler }
                    val days = (call.argument<Int>("days") ?: 1).coerceIn(1, 30)
                    result.success(readUsage(days))
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, voiceChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestMicrophone" -> {
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) result.success(true)
                    else { pendingMicResult = result; requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 914) }
                }
                "startRecording" -> result.success(startVoiceRecording(call.argument<String>("path") ?: ""))
                "pauseRecording" -> { if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) { recorder?.pause(); recordingPaused = true }; result.success(null) }
                "resumeRecording" -> { if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) { recorder?.resume(); recordingPaused = false }; result.success(null) }
                "stopRecording" -> result.success(stopVoiceRecording())
                "playRecording" -> {
                    try { playVoiceRecording(call.argument<String>("path") ?: ""); result.success(null) }
                    catch (error: Exception) { result.error("playback", error.message ?: "Recording is unavailable", null) }
                }
                "recordingDuration" -> {
                    try {
                        val source = java.io.File(call.argument<String>("path") ?: "")
                        require(source.isFile) { "Recording is missing" }
                        val playable = if (source.name.endsWith(".enc")) decryptAudioToCache(source) else source
                        try {
                            val metadata = android.media.MediaMetadataRetriever()
                            metadata.setDataSource(playable.absolutePath)
                            result.success(metadata.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L)
                            metadata.release()
                        } finally { if (playable != source) playable.delete() }
                    } catch (error: Exception) { result.error("duration", error.message ?: "Duration is unavailable", null) }
                }
                "pausePlayback" -> { if (player?.isPlaying == true) player?.pause(); result.success(null) }
                "resumePlayback" -> { player?.start(); result.success(null) }
                "encryptRecording" -> {
                    try { result.success(encryptAudio(call.argument<String>("path") ?: "")) }
                    catch (error: Exception) { result.error("encrypt", error.message ?: "Audio encryption failed", null) }
                }
                "stopPlayback" -> { stopVoicePlayback(); result.success(null) }
                "renameRecording" -> {
                    val sourcePath = call.argument<String>("path") ?: ""
                    val requestedName = call.argument<String>("name")?.trim().orEmpty()
                    val source = java.io.File(sourcePath)
                    val safeName = requestedName.replace(Regex("[^A-Za-z0-9 _-]"), "").trim()
                    if (!source.exists() || safeName.isBlank()) {
                        result.error("invalid", "Recording or name is unavailable", null)
                    } else {
                        val target = java.io.File(source.parentFile, "${safeName}_${System.currentTimeMillis()}${source.extension.let { ".$it" }}")
                        try {
                            source.inputStream().use { input ->
                                target.outputStream().use { output -> input.copyTo(output) }
                            }
                            result.success(target.absolutePath)
                        } catch (error: Exception) {
                            target.delete()
                            result.error("rename", error.message ?: "Could not rename this recording", null)
                        }
                    }
                }
                "deleteRecordingFile" -> {
                    val file = java.io.File(call.argument<String>("path") ?: "")
                    result.success(!file.exists() || file.delete())
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 914) {
            pendingMicResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            pendingMicResult = null
        }
    }

    private fun startVoiceRecording(path: String): Boolean {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED || path.isBlank()) return false
        try {
            java.io.File(path).parentFile?.mkdirs()
            @Suppress("DEPRECATION")
            val newRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(this) else MediaRecorder()
            newRecorder.setAudioSource(MediaRecorder.AudioSource.MIC)
            newRecorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            newRecorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            newRecorder.setAudioSamplingRate(44100)
            newRecorder.setAudioEncodingBitRate(96000)
            newRecorder.setOutputFile(path)
            newRecorder.prepare()
            newRecorder.start()
            recorder = newRecorder
            currentRecordingPath = path
            recordingPaused = false
            startOnDeviceRecognition()
            return true
        } catch (_: Exception) { recorder?.release(); recorder = null; return false }
    }

    private fun startOnDeviceRecognition() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || !SpeechRecognizer.isOnDeviceRecognitionAvailable(this)) {
            publishTranscriptionStatus("unavailable")
            return
        }
        try {
            val localRecognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            recognizer = localRecognizer
            localRecognizer.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onError(error: Int) {
                    publishTranscriptionStatus(if (error == SpeechRecognizer.ERROR_NO_MATCH || error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT) "no_speech" else "failed")
                }
                override fun onResults(results: Bundle?) { publishTranscript(results, true) }
                override fun onPartialResults(partialResults: Bundle?) { publishTranscript(partialResults, false) }
                override fun onEvent(eventType: Int, params: Bundle?) {}
            })
            localRecognizer.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            })
        } catch (_: Exception) { recognizer?.destroy(); recognizer = null; publishTranscriptionStatus("unavailable") }
    }

    private fun publishTranscript(results: Bundle?, final: Boolean) {
        val transcript = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
        if (!transcript.isNullOrBlank()) runOnUiThread {
            methodEngine?.dartExecutor?.binaryMessenger?.let {
                MethodChannel(it, voiceChannel).invokeMethod("transcript", transcript)
                if (final) MethodChannel(it, voiceChannel).invokeMethod("transcriptionStatus", "available")
            }
        }
    }

    private fun publishTranscriptionStatus(status: String) {
        runOnUiThread {
            methodEngine?.dartExecutor?.binaryMessenger?.let {
                MethodChannel(it, voiceChannel).invokeMethod("transcriptionStatus", status)
            }
        }
    }

    private fun stopVoiceRecording(): String? {
        val path = currentRecordingPath
        try { recognizer?.stopListening() } catch (_: Exception) {}
        recognizer?.destroy(); recognizer = null
        try { recorder?.stop() } catch (_: Exception) {}
        recorder?.release(); recorder = null
        currentRecordingPath = null
        recordingPaused = false
        return path
    }

    private fun playVoiceRecording(path: String) {
        stopVoicePlayback()
        val source = java.io.File(path)
        val playable = if (path.endsWith(".enc")) decryptAudioToCache(source) else source
        decryptedPlaybackFile = if (playable != source) playable else null
        try {
            player = MediaPlayer().apply {
                setDataSource(playable.absolutePath)
                setOnCompletionListener { it.release(); if (player === it) player = null; cleanupPlaybackFile() }
                prepare()
                start()
            }
        } catch (error: Exception) {
            cleanupPlaybackFile()
            throw error
        }
    }

    private val audioKeyAlias = "personal_phone_audio_aes_gcm_v1"
    private val audioMagic = "PPAUD001".toByteArray(Charsets.US_ASCII)

    private fun audioKey(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(audioKeyAlias, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(KeyGenParameterSpec.Builder(
            audioKeyAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build())
        return generator.generateKey()
    }

    private fun encryptAudio(path: String): String {
        val source = java.io.File(path)
        require(source.isFile) { "Recording file is missing" }
        val target = java.io.File(source.parentFile, source.name + ".enc")
        var reuseExisting = false
        if (target.exists()) {
            try {
                val verifiedExisting = decryptAudioToCache(target)
                reuseExisting = verifiedExisting.length() == source.length()
                verifiedExisting.delete()
            } catch (_: Exception) {
                target.delete()
            }
        }
        if (!reuseExisting) {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, audioKey())
            FileOutputStream(target).use { fileOutput ->
                fileOutput.write(audioMagic)
                fileOutput.write(cipher.iv)
                CipherOutputStream(fileOutput, cipher).use { encrypted ->
                    FileInputStream(source).use { input -> input.copyTo(encrypted) }
                }
            }
        }
        val verified = decryptAudioToCache(target)
        val valid = verified.length() == source.length()
        verified.delete()
        check(valid) { "Encrypted recording verification failed" }
        return target.absolutePath
    }

    private fun decryptAudioToCache(source: java.io.File): java.io.File {
        val temp = java.io.File(cacheDir, "voice_play_${System.currentTimeMillis()}_${source.nameWithoutExtension}.m4a")
        try {
            BufferedInputStream(FileInputStream(source)).use { input ->
                val magic = ByteArray(audioMagic.size)
                check(input.read(magic) == magic.size && magic.contentEquals(audioMagic)) {
                    "Encrypted recording format is invalid"
                }
                val iv = ByteArray(12)
                check(input.read(iv) == iv.size) { "Encrypted recording header is incomplete" }
                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(Cipher.DECRYPT_MODE, audioKey(), GCMParameterSpec(128, iv))
                CipherInputStream(input, cipher).use { decrypted ->
                    FileOutputStream(temp).use { output -> decrypted.copyTo(output) }
                }
            }
            check(temp.length() > 0L) { "Recording is empty" }
            return temp
        } catch (error: Exception) {
            temp.delete()
            throw error
        }
    }

    private fun stopVoicePlayback() {
        try { player?.stop() } catch (_: Exception) {}
        player?.release()
        player = null
        cleanupPlaybackFile()
    }

    private fun cleanupPlaybackFile() {
        decryptedPlaybackFile?.delete()
        decryptedPlaybackFile = null
    }

    override fun onDestroy() {
        stopVoiceRecording()
        stopVoicePlayback()
        methodEngine = null
        super.onDestroy()
    }

    private fun hasUsageAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        val mode = appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun notificationsAllowed(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
        return (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).areNotificationsEnabled()
    }

    private fun readUsage(days: Int): Map<String, Any> {
        val end = System.currentTimeMillis()
        val today = Calendar.getInstance().apply {
            timeInMillis = end
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val firstDay = (today.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -(days - 1)) }
        // One prior local day is used only to seed an app already foregrounded
        // at the selected period's first midnight. Flutter clips all intervals.
        val queryStart = (firstDay.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -1) }.timeInMillis
        val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val visible = packageManager.queryIntentActivities(launcher, 0).associateBy { it.activityInfo.packageName }
        val apps = visible.map { (pkg, app) ->
            mapOf(
                "packageName" to pkg,
                "name" to app.loadLabel(packageManager).toString(),
                "iconBase64" to appIcon(pkg),
            )
        }
        val rawEvents = mutableListOf<Map<String, Any>>()
        val events = manager.queryEvents(queryStart, end)
        val event = UsageEvents.Event()
        val foregroundTypes = setOf(
            UsageEvents.Event.MOVE_TO_FOREGROUND,
            UsageEvents.Event.MOVE_TO_BACKGROUND,
            UsageEvents.Event.ACTIVITY_RESUMED,
            UsageEvents.Event.ACTIVITY_PAUSED,
            UsageEvents.Event.ACTIVITY_STOPPED,
            UsageEvents.Event.SCREEN_NON_INTERACTIVE,
        )
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType in foregroundTypes) {
                rawEvents.add(
                    mapOf(
                        "at" to event.timeStamp,
                        "packageName" to (event.packageName ?: ""),
                        "type" to event.eventType,
                    ),
                )
            }
        }
        return mapOf("apps" to apps, "events" to rawEvents)
    }

    private fun appIcon(pkg: String): String {
        return try {
            val drawable = packageManager.getApplicationIcon(pkg)
            val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            val stream = java.io.ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
        } catch (_: Exception) { "" }
    }
}
