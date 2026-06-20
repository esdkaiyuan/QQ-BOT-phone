package com.example.qqbot_flutter

import android.content.Intent
import android.app.Activity
import android.app.ActivityManager
import android.os.Build
import android.os.Bundle
import android.net.Uri
import android.os.Environment
import android.provider.Settings
import android.provider.OpenableColumns
import android.util.Log
import androidx.annotation.NonNull
import com.example.qqbot_flutter.llama.LlamaNative
import com.example.qqbot_flutter.service.BotForegroundService
import com.example.qqbot_flutter.service.QQAccessibilityReplyService
import com.example.qqbot_flutter.service.QQNotificationListenerService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.qqbot_flutter/background_service"
    private val MODEL_CHANNEL = "com.qqbot_flutter/local_models"
    private val LOCAL_AI_CHANNEL = "com.qqbot_flutter/local_ai"
    private val TAG = "MainActivity"
    private val PICK_GGUF_REQUEST = 4207
    private val localAiExecutor = Executors.newSingleThreadExecutor()
    private var pendingModelPickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    val serviceIntent = Intent(this, BotForegroundService::class.java).apply {
                        action = BotForegroundService.ACTION_START
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(true)
                }
                "stopService" -> {
                    val serviceIntent = Intent(this, BotForegroundService::class.java).apply {
                        action = BotForegroundService.ACTION_STOP
                    }
                    startService(serviceIntent)
                    result.success(true)
                }
                "isBackgroundAllowed" -> result.success(true)
                "showNotification" -> {
                    val title = call.argument<String>("title") ?: "QQ Bot"
                    val body = call.argument<String>("body") ?: ""
                    Log.d(TAG, "Notification: $title - $body")
                    result.success(true)
                }
                "openAppSettings" -> result.success(true)
                "openNotificationListenerSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }
                "accessibilityReplyStatus" -> {
                    result.success(
                        mapOf(
                            "enabled" to QQAccessibilityReplyService.isConnected(),
                            "pending" to QQAccessibilityReplyService.hasPendingReply(),
                            "message" to QQAccessibilityReplyService.lastStatus()
                        )
                    )
                }
                "drainQQNotifications" -> result.success(QQNotificationListenerService.drainMessages())
                "replyQQNotification" -> {
                    val id = call.argument<String>("id")
                    val message = call.argument<String>("message")
                    if (id.isNullOrBlank() || message.isNullOrBlank()) {
                        result.error("INVALID_REPLY_ARGS", "通知 ID 和回复内容不能为空", null)
                    } else {
                        result.success(QQNotificationListenerService.reply(id, message))
                    }
                }
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("INVALID_URL", "URL 不能为空", null)
                    } else {
                        openUrl(url)
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MODEL_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scanPocketPalModels" -> result.success(scanPocketPalModels())
                "hasAllFilesAccess" -> result.success(hasAllFilesAccess())
                "openAllFilesAccessSettings" -> {
                    openAllFilesAccessSettings()
                    result.success(null)
                }
                "pickGgufModel" -> pickGgufModel(result)
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCAL_AI_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "runtimeStatus" -> result.success(localAIRuntimeStatus())
                "prepareModel" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_MODEL_PATH", "模型路径不能为空", null)
                    } else {
                        try {
                            result.success(prepareModelPath(path))
                        } catch (error: Exception) {
                            result.error("PREPARE_MODEL_FAILED", error.message, null)
                        }
                    }
                }
                "generate" -> {
                    val modelPath = call.argument<String>("modelPath")
                    val prompt = call.argument<String>("prompt")
                    val temperature = call.argument<Double>("temperature")?.toFloat() ?: 0.7f
                    val maxTokens = (call.argument<Int>("maxTokens") ?: 128).coerceIn(16, 256)
                    if (modelPath.isNullOrBlank() || prompt.isNullOrBlank()) {
                        result.error("INVALID_GENERATE_ARGS", "模型路径和 Prompt 不能为空", null)
                        return@setMethodCallHandler
                    }
                    localAiExecutor.execute {
                        try {
                            val preparedPath = prepareModelPath(modelPath)
                            validateLocalModelCapacity(preparedPath)
                            val text = LlamaNative.generate(
                                preparedPath,
                                prompt,
                                temperature,
                                maxTokens,
                                1024,
                                Runtime.getRuntime().availableProcessors().coerceIn(2, 4)
                            )
                            runOnUiThread { result.success(text) }
                        } catch (error: Throwable) {
                            runOnUiThread {
                                result.error("LOCAL_AI_GENERATE_FAILED", error.message, null)
                            }
                        }
                    }
                }
                "dispose" -> {
                    try {
                        LlamaNative.dispose()
                    } catch (_: Throwable) {
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_GGUF_REQUEST) return

        val result = pendingModelPickResult
        pendingModelPickResult = null
        if (result == null) return

        if (resultCode != Activity.RESULT_OK) {
            result.success(null)
            return
        }

        val uri = data?.data
        if (uri == null) {
            result.success(null)
            return
        }

        try {
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION
            )
        } catch (_: Exception) {
            // Some providers do not support persistable permissions.
        }

        result.success(modelInfoFromUri(uri))
    }

    private fun hasAllFilesAccess(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.R ||
            Environment.isExternalStorageManager()
    }

    private fun openAllFilesAccessSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val intent = Intent(
                Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivity(intent)
        } else {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            })
        }
    }

    private fun openUrl(url: String) {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun pickGgufModel(result: MethodChannel.Result) {
        if (pendingModelPickResult != null) {
            result.error("PICK_IN_PROGRESS", "已有文件选择正在进行", null)
            return
        }
        pendingModelPickResult = result

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/octet-stream", "application/gguf", "*/*"))
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }

        try {
            startActivityForResult(intent, PICK_GGUF_REQUEST)
        } catch (error: Exception) {
            pendingModelPickResult = null
            result.error("PICK_FAILED", error.message, null)
        }
    }

    private fun modelInfoFromUri(uri: Uri): Map<String, Any> {
        var displayName = uri.lastPathSegment ?: "本地模型.gguf"
        var size = 0L

        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
            if (cursor.moveToFirst()) {
                if (nameIndex >= 0) {
                    displayName = cursor.getString(nameIndex) ?: displayName
                }
                if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    size = cursor.getLong(sizeIndex)
                }
            }
        }

        return mapOf(
            "name" to modelDisplayName(displayName.removeSuffix(".gguf").removeSuffix(".GGUF")),
            "path" to uri.toString(),
            "sizeBytes" to size,
            "source" to "手动选择"
        )
    }

    private fun localAIRuntimeStatus(): Map<String, Any> {
        val nativeDir = applicationInfo.nativeLibraryDir ?: ""
        val available = try {
            LlamaNative.isRuntimeAvailable()
        } catch (_: Throwable) {
            false
        }
        val message = if (available) "本地 llama.cpp 推理运行库可用" else "本地 llama.cpp 推理运行库加载失败"
        return mapOf(
            "available" to available,
            "message" to message,
            "nativeLibraryDir" to nativeDir
        )
    }

    private fun prepareModelPath(path: String): String {
        if (!path.startsWith("content://")) {
            val file = File(path)
            if (!file.exists() || !file.canRead()) {
                throw IllegalArgumentException("模型文件不可读取: $path")
            }
            return file.absolutePath
        }

        val uri = Uri.parse(path)
        val name = safeModelFileName(modelInfoFromUri(uri)["name"].toString())
        val targetDir = File(filesDir, "models")
        if (!targetDir.exists()) targetDir.mkdirs()
        val target = File(targetDir, "$name.gguf")

        contentResolver.openInputStream(uri).use { input ->
            if (input == null) throw IllegalArgumentException("无法打开模型文件: $path")
            target.outputStream().use { output ->
                input.copyTo(output)
            }
        }

        return target.absolutePath
    }

    private fun validateLocalModelCapacity(path: String) {
        val file = File(path)
        val modelSize = file.length()
        val memoryInfo = ActivityManager.MemoryInfo()
        val manager = getSystemService(ActivityManager::class.java)
        manager.getMemoryInfo(memoryInfo)
        val available = memoryInfo.availMem
        val required = (modelSize * 1.35).toLong() + 512L * 1024L * 1024L
        if (available < required) {
            throw IllegalStateException(
                "可用内存不足，模型约 ${modelSize / 1024 / 1024}MB，当前可用约 ${available / 1024 / 1024}MB。请换 1B/1.5B 的 Q4 小模型，或关闭后台应用后再试。"
            )
        }
    }

    private fun safeModelFileName(name: String): String {
        val normalized = name
            .replace(Regex("[^A-Za-z0-9._-]+"), "-")
            .trim('-', '.', '_')
        return normalized.ifBlank { "local-model" }
    }

    private fun scanPocketPalModels(): List<Map<String, Any>> {
        val roots = linkedMapOf(
            "/storage/emulated/0/Android/data/com.pocketpalai/files" to "PocketPal",
            "/storage/emulated/0/Android/data/com.pocketpal.ai/files" to "PocketPal",
            "/storage/emulated/0/Android/data/com.pocketpal/files" to "PocketPal",
            "/storage/emulated/0/Android/media/com.pocketpalai" to "PocketPal Media",
            "/storage/emulated/0/Android/media/com.pocketpal.ai" to "PocketPal Media",
            "/storage/emulated/0/Android/media/com.pocketpal" to "PocketPal Media",
            "/storage/emulated/0/Download" to "下载目录",
            "/storage/emulated/0/Documents" to "文档目录",
            "/storage/emulated/0/PocketPal" to "PocketPal",
            "/sdcard/Android/data/com.pocketpalai/files" to "PocketPal",
            "/sdcard/Android/data/com.pocketpal.ai/files" to "PocketPal",
            "/sdcard/Android/data/com.pocketpal/files" to "PocketPal",
            "/sdcard/Android/media/com.pocketpalai" to "PocketPal Media",
            "/sdcard/Android/media/com.pocketpal.ai" to "PocketPal Media",
            "/sdcard/Android/media/com.pocketpal" to "PocketPal Media",
            "/sdcard/Download" to "下载目录",
            "/sdcard/Documents" to "文档目录",
            "/sdcard/PocketPal" to "PocketPal"
        )
        val found = linkedMapOf<String, Map<String, Any>>()
        roots.forEach { (path, source) ->
            scanDir(File(path), source, found, 0)
        }
        return found.values.toList().sortedWith(
            compareBy<Map<String, Any>> { it["source"].toString() }
                .thenBy { it["name"].toString() }
        )
    }

    private fun scanDir(
        dir: File,
        source: String,
        found: LinkedHashMap<String, Map<String, Any>>,
        depth: Int
    ) {
        if (depth > 8 || found.size >= 200 || !dir.exists() || !dir.canRead()) return
        val files = try {
            dir.listFiles()
        } catch (_: SecurityException) {
            null
        } ?: return

        for (file in files) {
            if (found.size >= 200) return
            if (file.isDirectory) {
                scanDir(file, source, found, depth + 1)
            } else if (file.extension.equals("gguf", ignoreCase = true)) {
                found[file.absolutePath] = mapOf(
                    "name" to modelDisplayName(file.nameWithoutExtension),
                    "path" to file.absolutePath,
                    "sizeBytes" to file.length(),
                    "source" to source
                )
            }
        }
    }

    private fun modelDisplayName(name: String): String {
        return name
            .replace('_', '-')
            .replace(Regex("-{2,}"), "-")
            .trim('-')
    }
}
