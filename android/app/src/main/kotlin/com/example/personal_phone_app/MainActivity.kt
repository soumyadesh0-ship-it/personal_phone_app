package com.example.personal_phone_app

import android.app.AppOpsManager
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodEngine = flutterEngine
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasUsageAccess" -> result.success(hasUsageAccess())
                "openUsageAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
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
                "playRecording" -> { playVoiceRecording(call.argument<String>("path") ?: ""); result.success(null) }
                "stopPlayback" -> { player?.stop(); player?.release(); player = null; result.success(null) }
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
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || !SpeechRecognizer.isOnDeviceRecognitionAvailable(this)) return
        try {
            val localRecognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            recognizer = localRecognizer
            localRecognizer.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onError(error: Int) {}
                override fun onResults(results: Bundle?) { publishTranscript(results) }
                override fun onPartialResults(partialResults: Bundle?) { publishTranscript(partialResults) }
                override fun onEvent(eventType: Int, params: Bundle?) {}
            })
            localRecognizer.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            })
        } catch (_: Exception) { recognizer?.destroy(); recognizer = null }
    }

    private fun publishTranscript(results: Bundle?) {
        val transcript = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
        if (!transcript.isNullOrBlank()) runOnUiThread {
            methodEngine?.dartExecutor?.binaryMessenger?.let { MethodChannel(it, voiceChannel).invokeMethod("transcript", transcript) }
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
        player?.release()
        player = MediaPlayer().apply { setDataSource(path); setOnCompletionListener { it.release(); if (player === it) player = null }; prepare(); start() }
    }

    override fun onDestroy() {
        stopVoiceRecording()
        player?.release(); player = null
        methodEngine = null
        super.onDestroy()
    }

    private fun hasUsageAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        val mode = appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun readUsage(days: Int): List<Map<String, Any>> {
        val end = System.currentTimeMillis()
        val start = if (days == 1) {
            Calendar.getInstance().apply { timeInMillis = end; set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0) }.timeInMillis
        } else end - days * 24L * 60 * 60 * 1000
        val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val stats = manager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val visible = packageManager.queryIntentActivities(launcher, 0).associateBy { it.activityInfo.packageName }
        val details = readUsageDetails(manager, start, end)
        return stats.filter { it.totalTimeInForeground > 0 && visible.containsKey(it.packageName) }
            .groupBy { it.packageName }.map { (pkg, entries) ->
                val app = visible[pkg]!!
                mapOf("packageName" to pkg, "name" to app.loadLabel(packageManager).toString(),
                    "usageMs" to entries.sumOf { it.totalTimeInForeground },
                    "iconBase64" to appIcon(pkg),
                    "hourlyMs" to (details[pkg]?.get("hourlyMs") ?: List(24) { 0L }),
                    "timeline" to (details[pkg]?.get("timeline") ?: emptyList<Map<String, Any>>()))
            }.sortedByDescending { it["usageMs"] as Long }
    }

    private fun readUsageDetails(manager: UsageStatsManager, start: Long, end: Long): Map<String, Map<String, Any>> {
        val hourly = mutableMapOf<String, MutableList<Long>>()
        val timeline = mutableMapOf<String, MutableList<Map<String, Any>>>()
        val events = manager.queryEvents(start, end)
        val event = UsageEvents.Event()
        var activePackage: String? = null
        var activeSince = 0L
        fun addSegment(pkg: String?, from: Long, until: Long) {
            if (pkg == null || until <= from) return
            val buckets = hourly.getOrPut(pkg) { MutableList(24) { 0L } }
            var cursor = from
            while (cursor < until) {
                val nextHour = Calendar.getInstance().apply { timeInMillis = cursor; add(Calendar.HOUR_OF_DAY, 1); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0) }.timeInMillis
                val hourEnd = minOf(until, nextHour)
                val hour = Calendar.getInstance().apply { timeInMillis = cursor }.get(Calendar.HOUR_OF_DAY)
                buckets[hour] += hourEnd - cursor
                cursor = hourEnd
            }
        }
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val type = event.eventType
            if (type == UsageEvents.Event.ACTIVITY_RESUMED || type == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                timeline.getOrPut(event.packageName) { mutableListOf() }.add(mapOf("at" to event.timeStamp, "label" to "App opened"))
            } else if (type == UsageEvents.Event.ACTIVITY_PAUSED || type == UsageEvents.Event.ACTIVITY_STOPPED || type == UsageEvents.Event.MOVE_TO_BACKGROUND) {
                timeline.getOrPut(event.packageName) { mutableListOf() }.add(mapOf("at" to event.timeStamp, "label" to "App left foreground"))
            }
            if (type == UsageEvents.Event.ACTIVITY_RESUMED || type == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                addSegment(activePackage, activeSince, event.timeStamp)
                activePackage = event.packageName
                activeSince = event.timeStamp
            } else if (type == UsageEvents.Event.ACTIVITY_PAUSED || type == UsageEvents.Event.ACTIVITY_STOPPED || type == UsageEvents.Event.MOVE_TO_BACKGROUND) {
                if (activePackage == event.packageName) addSegment(activePackage, activeSince, event.timeStamp)
                activePackage = null
            }
        }
        addSegment(activePackage, activeSince, end)
        return (hourly.keys + timeline.keys).associateWith { pkg ->
            mapOf("hourlyMs" to (hourly[pkg] ?: List(24) { 0L }), "timeline" to (timeline[pkg] ?: mutableListOf()).takeLast(12))
        }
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
