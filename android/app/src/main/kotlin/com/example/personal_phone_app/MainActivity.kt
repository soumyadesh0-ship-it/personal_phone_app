package com.example.personal_phone_app

import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.NotificationChannel
import android.app.Notification
import android.app.PendingIntent
import android.app.AlarmManager
import android.app.Activity
import android.app.usage.UsageStatsManager
import android.app.usage.UsageEvents
import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.Base64
import android.content.Context
import android.content.Intent
import android.content.BroadcastReceiver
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
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.io.FileOutputStream
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.FileInputStream
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec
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
    private var pendingNotificationResult: MethodChannel.Result? = null
    private var pendingCalendarResult: MethodChannel.Result? = null
    private var pendingBackupResult: MethodChannel.Result? = null
    private var pendingBackupArgs: Map<*, *>? = null
    private var pendingBackupImportPassword: String? = null
    private var currentRecordingPath: String? = null
    private var recordingPaused = false
    private var methodEngine: FlutterEngine? = null
    private var decryptedPlaybackFile: java.io.File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodEngine = flutterEngine
        cacheDir.listFiles()?.filter { it.name.startsWith("voice_play_") }?.forEach { it.delete() }
        cacheDir.listFiles()?.filter { it.name.startsWith("backup_restore_") || it.name.startsWith("ppa_snapshot_") }?.forEach { it.deleteRecursively() }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasUsageAccess" -> result.success(hasUsageAccess())
                "getPermissionStatuses" -> result.success(mapOf(
                    "microphone" to (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED),
                    "usageAccess" to hasUsageAccess(),
                    "notifications" to notificationsAllowed(),
                ))
                "notificationsAllowed" -> result.success(notificationsAllowed())
                "requestNotifications" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || notificationsAllowed()) result.success(notificationsAllowed())
                    else { pendingNotificationResult = result; requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 915) }
                }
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
                "getInstalledApps" -> result.success(installedApps())
                "scheduleUsageReminder" -> {
                    try { scheduleUsageReminder(call.arguments as Map<*, *>); result.success(null) }
                    catch (error: Exception) { result.error("schedule", error.message ?: "Could not schedule reminder", null) }
                }
                "cancelUsageReminder" -> {
                    cancelUsageReminder(call.argument<String>("packageName") ?: ""); result.success(null)
                }
                "cancelAllUsageReminders" -> { cancelAllUsageReminders(); result.success(null) }
                "backupExport" -> {
                    pendingBackupResult = result
                    pendingBackupArgs = call.arguments as? Map<*, *>
                    startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE); type = "application/octet-stream"
                        putExtra(Intent.EXTRA_TITLE, "personal-phone-backup.ppab")
                    }, 916)
                }
                "backupImport" -> {
                    pendingBackupResult = result
                    pendingBackupImportPassword = call.argument<String>("password")
                    startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE); type = "application/octet-stream"
                    }, 917)
                }
                "protectRestoredAudio" -> {
                    try { result.success(protectRestoredAudio(call.argument<String>("sourcePath") ?: "", call.argument<String>("targetPath") ?: "")) }
                    catch (error: Exception) { result.error("audio_restore", error.message ?: "Could not secure restored audio", null) }
                }
                "cleanupBackupStage" -> {
                    val target = java.io.File(call.argument<String>("path") ?: "")
                    if (target.canonicalPath.startsWith(cacheDir.canonicalPath + java.io.File.separator) && target.name.startsWith("backup_restore_")) target.deleteRecursively()
                    result.success(null)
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CalendarContractHelper.CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermissions" -> result.success(CalendarContractHelper.hasPermissions(this))
                    "requestPermissions" -> {
                        if (CalendarContractHelper.hasPermissions(this)) {
                            result.success(true)
                        } else {
                            pendingCalendarResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR),
                                920,
                            )
                        }
                    }
                    "listCalendars" -> result.success(CalendarContractHelper.listCalendars(this))
                    "readEvents" -> {
                        val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                        val endMs = (call.argument<Number>("endMs"))?.toLong() ?: 0L
                        result.success(CalendarContractHelper.readEvents(this, startMs, endMs))
                    }
                    "insertBlock" -> {
                        val calendarId = call.argument<String>("calendarId")?.toLongOrNull()
                        val title = call.argument<String>("title") ?: ""
                        val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                        val endMs = (call.argument<Number>("endMs"))?.toLong() ?: 0L
                        val note = call.argument<String>("note") ?: ""
                        if (calendarId == null || title.isBlank() || endMs <= startMs) {
                            result.error("invalid_args", "Calendar ID, title, and valid time range are required.", null)
                        } else {
                            result.success(CalendarContractHelper.insertBlockEvent(this, calendarId, title, startMs, endMs, note))
                        }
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
        if (requestCode == 915) {
            pendingNotificationResult?.success(notificationsAllowed())
            pendingNotificationResult = null
        }
        if (requestCode == 920) {
            pendingCalendarResult?.success(CalendarContractHelper.hasPermissions(this))
            pendingCalendarResult = null
        }
    }

    @Deprecated("Android file picker callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 916 && requestCode != 917) return
        val result = pendingBackupResult ?: return
        try {
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                result.error("cancelled", "Backup file selection was cancelled", null)
                return
            }
            if (requestCode == 916) {
                val args = pendingBackupArgs ?: error("Backup data was not provided")
                exportBackup(data.data!!, args)
                result.success(true)
            } else {
                result.success(importBackup(data.data!!, pendingBackupImportPassword ?: ""))
            }
        } catch (error: Exception) {
            result.error("backup", error.message ?: "Backup operation failed", null)
        } finally {
            pendingBackupResult = null
            pendingBackupArgs = null
            pendingBackupImportPassword = null
        }
    }

    private fun installedApps(): List<Map<String, String>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        @Suppress("DEPRECATION")
        return packageManager.queryIntentActivities(intent, 0).mapNotNull { info ->
            val pkg = info.activityInfo?.packageName ?: return@mapNotNull null
            if (pkg == packageName) return@mapNotNull null
            mapOf("packageName" to pkg, "name" to info.loadLabel(packageManager).toString())
        }.distinctBy { it["packageName"] }.sortedBy { it["name"]?.lowercase() }
    }

    private fun scheduleUsageReminder(args: Map<*, *>) {
        val pkg = args["packageName"] as String
        val app = args["appName"] as String
        val used = (args["usedMillis"] as Number).toLong()
        val limit = (args["limitMinutes"] as Number).toInt()
        val before = (args["beforeMinutes"] as Number).toInt()
        val beforeEnabled = args["remindBefore"] as Boolean
        val limitEnabled = args["remindAtLimit"] as Boolean
        cancelUsageReminder(pkg)
        val targets = mutableListOf<Pair<String, Int>>()
        if (beforeEnabled && before > 0 && limit > before) targets.add("before" to (limit - before))
        if (limitEnabled) targets.add("limit" to limit)
        val day = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
        val sentPrefs = getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val plans = targets.filter { (it.second * 60_000L > used) ||
            !sentPrefs.getBoolean("sent:$pkg:$day:${it.first}:${it.second}", false) }
        val list = JSONArray()
        val prefs = getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val manager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for ((key, target) in plans) {
            val data = JSONObject().put("packageName", pkg).put("appName", app)
                .put("thresholdMinutes", target).put("thresholdKey", key).put("dayKey", day)
            list.put(data)
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,
                System.currentTimeMillis() + (target * 60_000L - used).coerceAtLeast(1_000L),
                reminderIntent(data))
        }
        prefs.edit().putString("plans:$pkg", list.toString()).apply()
        if (plans.isNotEmpty()) scheduleDailyReminderReset(this)
    }

    private fun reminderIntent(data: JSONObject): PendingIntent {
        val intent = Intent(this, ScreenTimeReminderReceiver::class.java).apply {
            action = "com.example.personal_phone_app.SCREEN_TIME_REMINDER"
            putExtra("packageName", data.getString("packageName"))
            putExtra("appName", data.getString("appName"))
            putExtra("thresholdMinutes", data.getInt("thresholdMinutes"))
            putExtra("thresholdKey", data.getString("thresholdKey"))
            putExtra("dayKey", data.getString("dayKey"))
        }
        val requestId = (data.getString("packageName") + data.getString("thresholdKey")).hashCode()
        return PendingIntent.getBroadcast(this, requestId, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun cancelUsageReminder(pkg: String) {
        val prefs = getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val list = JSONArray(prefs.getString("plans:$pkg", "[]"))
        val manager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until list.length()) manager.cancel(reminderIntent(list.getJSONObject(i)))
        prefs.edit().remove("plans:$pkg").apply()
    }

    private fun cancelAllUsageReminders() {
        val prefs = getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val packages = prefs.all.keys.filter { it.startsWith("plans:") }.map { it.removePrefix("plans:") }
        for (pkg in packages) cancelUsageReminder(pkg)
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

    private fun backupKey(password: String, salt: ByteArray): SecretKeySpec {
        require(password.length >= 10) { "Use a backup password of at least 10 characters" }
        val spec = PBEKeySpec(password.toCharArray(), salt, 450_000, 256)
        return try { SecretKeySpec(SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded, "AES") }
        finally { spec.clearPassword() }
    }

    private fun sha256(file: java.io.File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) { val count = input.read(buffer); if (count < 0) break; digest.update(buffer, 0, count) }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private fun exportBackup(uri: android.net.Uri, args: Map<*, *>) {
        val snapshot = java.io.File(args["snapshotPath"] as String)
        require(snapshot.isFile) { "Backup snapshot is missing" }
        val password = args["password"] as String
        val schema = (args["schemaVersion"] as Number).toInt()
        val audioItems = (args["audio"] as? List<*>)?.map { it as Map<*, *> } ?: emptyList()
        val decrypted = mutableListOf<Pair<String, java.io.File>>()
        val temporaryFiles = mutableListOf<java.io.File>()
        try {
            val audioManifest = JSONArray()
            for (item in audioItems) {
                val entryId = item["entryId"] as String
                require(entryId.matches(Regex("[A-Za-z0-9_-]{1,100}"))) { "Backup contains an invalid recording ID" }
                val encrypted = java.io.File(item["path"] as String)
                require(encrypted.isFile) { "A voice recording is missing; backup was not created" }
                val plain = if (encrypted.name.endsWith(".enc")) decryptAudioToCache(encrypted) else encrypted
                decrypted.add(entryId to plain)
                if (plain != encrypted) temporaryFiles.add(plain)
                audioManifest.put(JSONObject().put("entryId", entryId).put("name", "audio/$entryId.m4a").put("sha256", sha256(plain)))
            }
            val manifest = JSONObject().put("formatVersion", 1).put("schemaVersion", schema)
                .put("snapshotSha256", sha256(snapshot)).put("audio", audioManifest)
            val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
            val nonce = ByteArray(12).also { SecureRandom().nextBytes(it) }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, backupKey(password, salt), GCMParameterSpec(128, nonce))
            contentResolver.openOutputStream(uri, "wt")!!.use { raw ->
                raw.write("PPAB001".toByteArray(Charsets.US_ASCII)); raw.write(salt); raw.write(nonce)
                ZipOutputStream(BufferedOutputStream(CipherOutputStream(raw, cipher))).use { zip ->
                    zip.putNextEntry(ZipEntry("snapshot.json")); FileInputStream(snapshot).use { it.copyTo(zip) }; zip.closeEntry()
                    for ((entryId, file) in decrypted) {
                        zip.putNextEntry(ZipEntry("audio/$entryId.m4a")); FileInputStream(file).use { it.copyTo(zip) }; zip.closeEntry()
                    }
                    zip.putNextEntry(ZipEntry("manifest.json")); zip.write(manifest.toString().toByteArray(Charsets.UTF_8)); zip.closeEntry()
                }
            }
            val verification = importBackup(uri, password)
            java.io.File(verification["stagePath"] as String).deleteRecursively()
        } finally { temporaryFiles.forEach { it.delete() } }
    }

    private fun importBackup(uri: android.net.Uri, password: String): Map<String, Any> {
        require(password.length >= 10) { "Enter the backup password" }
        val stage = java.io.File(cacheDir, "backup_restore_${System.currentTimeMillis()}").apply { mkdirs() }
        val zipFile = java.io.File(stage, "payload.zip")
        try {
            contentResolver.openInputStream(uri)!!.use { input ->
                val magic = ByteArray(7); require(input.read(magic) == 7 && String(magic, Charsets.US_ASCII) == "PPAB001") { "Unsupported backup format" }
                val salt = ByteArray(16); val nonce = ByteArray(12)
                require(input.read(salt) == salt.size && input.read(nonce) == nonce.size) { "Backup header is incomplete" }
                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(Cipher.DECRYPT_MODE, backupKey(password, salt), GCMParameterSpec(128, nonce))
                CipherInputStream(input, cipher).use { decrypted -> FileOutputStream(zipFile).use { decrypted.copyTo(it) } }
            }
            val snapshot = java.io.File(stage, "snapshot.json")
            val manifestFile = java.io.File(stage, "manifest.json")
            val seen = mutableSetOf<String>()
            var totalExpanded = 0L
            ZipInputStream(FileInputStream(zipFile)).use { zip ->
                while (true) {
                    val entry = zip.nextEntry ?: break
                    val name = entry.name
                    require(!name.startsWith("/") && !name.contains("..") && (name == "snapshot.json" || name == "manifest.json" || name.startsWith("audio/"))) { "Backup archive contains an invalid path" }
                    require(!entry.isDirectory && seen.add(name) && seen.size <= 10_000) { "Backup archive contains duplicate or excessive entries" }
                    val output = when (name) {
                        "snapshot.json" -> snapshot
                        "manifest.json" -> manifestFile
                        else -> java.io.File(stage, name)
                    }
                    output.parentFile?.mkdirs()
                    FileOutputStream(output).use { sink ->
                        val buffer = ByteArray(64 * 1024)
                        while (true) {
                            val read = zip.read(buffer)
                            if (read < 0) break
                            totalExpanded += read
                            require(totalExpanded <= 8L * 1024 * 1024 * 1024) { "Backup archive is too large" }
                            sink.write(buffer, 0, read)
                        }
                    }
                    zip.closeEntry()
                }
            }
            require(snapshot.isFile && manifestFile.isFile) { "Backup is incomplete" }
            val manifest = JSONObject(manifestFile.readText())
            require(manifest.optInt("formatVersion") == 1) { "Unsupported backup version" }
            require(sha256(snapshot) == manifest.getString("snapshotSha256")) { "Database snapshot integrity check failed" }
            val audio = mutableMapOf<String, String>()
            val entries = manifest.getJSONArray("audio")
            for (i in 0 until entries.length()) {
                val item = entries.getJSONObject(i)
                val entryId = item.getString("entryId")
                require(entryId.matches(Regex("[A-Za-z0-9_-]{1,100}")) && item.getString("name") == "audio/$entryId.m4a" && !audio.containsKey(entryId)) { "Backup audio manifest is invalid" }
                val file = java.io.File(stage, "audio/$entryId.m4a")
                require(file.isFile && sha256(file) == item.getString("sha256")) { "A recording is missing or corrupted" }
                audio[entryId] = file.absolutePath
            }
            zipFile.delete()
            return mapOf("stagePath" to stage.absolutePath, "snapshotPath" to snapshot.absolutePath,
                "schemaVersion" to manifest.getInt("schemaVersion"), "audio" to audio)
        } catch (error: Exception) {
            stage.deleteRecursively()
            throw error
        }
    }

    private fun protectRestoredAudio(sourcePath: String, targetPath: String): String {
        val source = java.io.File(sourcePath)
        val target = java.io.File(targetPath)
        require(source.isFile && target.canonicalPath.startsWith(filesDir.canonicalPath + java.io.File.separator)) { "Restore audio path is invalid" }
        target.parentFile?.mkdirs()
        source.copyTo(target, overwrite = false)
        return try {
            val encrypted = encryptAudio(target)
            target.delete()
            encrypted
        } catch (error: Exception) { target.delete(); throw error }
    }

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
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = manager.getNotificationChannel("screen_time_reminders")
            if (channel != null && channel.importance == NotificationManager.IMPORTANCE_NONE) return false
        }
        return true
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

class ScreenTimeReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == "com.example.personal_phone_app.DAILY_RESET") {
            scheduleNextLocalDay(context)
            return
        }
        val pkg = intent.getStringExtra("packageName") ?: return
        val app = intent.getStringExtra("appName") ?: pkg
        val threshold = intent.getIntExtra("thresholdMinutes", 0)
        val thresholdKey = intent.getStringExtra("thresholdKey") ?: "limit"
        val dayKey = intent.getStringExtra("dayKey") ?: return
        val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
        if (today != dayKey || threshold <= 0) return
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        if (appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, android.os.Process.myUid(), context.packageName) != AppOpsManager.MODE_ALLOWED) return
        val now = System.currentTimeMillis()
        val start = java.util.Calendar.getInstance().apply {
            set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0)
            set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0)
        }.timeInMillis
        val usage = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val used = try {
            @Suppress("DEPRECATION")
            usage.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, now)
                .filter { it.packageName == pkg }.sumOf { it.totalTimeInForeground }
        } catch (_: Exception) { 0L }
        val target = threshold * 60_000L
        if (used < target) {
            val again = Intent(context, ScreenTimeReminderReceiver::class.java).apply {
                action = intent.action
                putExtras(intent)
            }
            val id = (pkg + thresholdKey).hashCode()
            val pending = PendingIntent.getBroadcast(context, id, again, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP, now + (target - used).coerceAtLeast(15 * 60_000L), pending)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!manager.areNotificationsEnabled()) return
        val prefs = context.getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val dedupe = "sent:$pkg:$dayKey:$thresholdKey:$threshold"
        if (prefs.getBoolean(dedupe, false)) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(NotificationChannel("screen_time_reminders", "Screen time reminders", NotificationManager.IMPORTANCE_DEFAULT))
        }
        val title = if (thresholdKey == "before") "$app is nearing its limit" else "$app reached its limit"
        val notification = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, "screen_time_reminders")
        } else {
            @Suppress("DEPRECATION") Notification.Builder(context)
        }.setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText("Today: at least ${threshold} minutes. This is a reminder; the app is not blocked.")
            .setAutoCancel(true).build()
        manager.notify((pkg + thresholdKey).hashCode(), notification)
        prefs.edit().putBoolean(dedupe, true).apply()
    }

    private fun scheduleNextLocalDay(context: Context) {
        val prefs = context.getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val nowCalendar = java.util.Calendar.getInstance()
        val nextMidnight = java.util.Calendar.getInstance().apply {
            add(java.util.Calendar.DAY_OF_YEAR, 1)
            set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0)
            set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0)
        }.timeInMillis
        for ((storedKey, raw) in prefs.all) {
            if (!storedKey.startsWith("plans:") || raw !is String) continue
            val oldPlans = try { JSONArray(raw) } catch (_: Exception) { continue }
            val updated = JSONArray()
            for (i in 0 until oldPlans.length()) {
                val plan = oldPlans.optJSONObject(i) ?: continue
                plan.put("dayKey", java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(nowCalendar.time))
                updated.put(plan)
                val pkg = plan.optString("packageName")
                val thresholdKey = plan.optString("thresholdKey")
                val broadcast = Intent(context, ScreenTimeReminderReceiver::class.java).apply {
                    action = "com.example.personal_phone_app.SCREEN_TIME_REMINDER"
                    putExtra("packageName", pkg); putExtra("appName", plan.optString("appName"))
                    putExtra("thresholdMinutes", plan.optInt("thresholdMinutes"))
                    putExtra("thresholdKey", thresholdKey); putExtra("dayKey", plan.optString("dayKey"))
                }
                val pending = PendingIntent.getBroadcast(context, (pkg + thresholdKey).hashCode(), broadcast,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,
                    nextMidnight + plan.optInt("thresholdMinutes") * 60_000L, pending)
            }
            prefs.edit().putString(storedKey, updated.toString()).apply()
        }
        scheduleDailyReminderReset(context)
    }
}

class ScreenTimeReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != "android.intent.action.MY_PACKAGE_REPLACED") return
        val prefs = context.getSharedPreferences("screen_time_reminders", Context.MODE_PRIVATE)
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        scheduleDailyReminderReset(context)
        for ((key, raw) in prefs.all) {
            if (!key.startsWith("plans:") || raw !is String) continue
            val plans = try { JSONArray(raw) } catch (_: Exception) { continue }
            for (i in 0 until plans.length()) {
                val data = plans.optJSONObject(i) ?: continue
                val pkg = data.optString("packageName")
                val thresholdKey = data.optString("thresholdKey")
                val day = data.optString("dayKey")
                val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                if (day != today) continue
                val broadcast = Intent(context, ScreenTimeReminderReceiver::class.java).apply {
                    action = "com.example.personal_phone_app.SCREEN_TIME_REMINDER"
                    putExtra("packageName", pkg); putExtra("appName", data.optString("appName"))
                    putExtra("thresholdMinutes", data.optInt("thresholdMinutes"))
                    putExtra("thresholdKey", thresholdKey); putExtra("dayKey", day)
                }
                val pending = PendingIntent.getBroadcast(context, (pkg + thresholdKey).hashCode(), broadcast,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + 60_000L, pending)
            }
        }
    }
}

private fun scheduleDailyReminderReset(context: Context) {
    val intent = Intent(context, ScreenTimeReminderReceiver::class.java).apply {
        action = "com.example.personal_phone_app.DAILY_RESET"
    }
    val pending = PendingIntent.getBroadcast(context, 59017, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    val nextMidnight = java.util.Calendar.getInstance().apply {
        add(java.util.Calendar.DAY_OF_YEAR, 1)
        set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0)
        set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0)
    }.timeInMillis
    (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nextMidnight, pending)
}
