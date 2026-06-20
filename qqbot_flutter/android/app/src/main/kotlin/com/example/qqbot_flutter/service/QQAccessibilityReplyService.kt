package com.example.qqbot_flutter.service

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import com.example.qqbot_flutter.ReturnToAppActivity
import java.util.Locale
import java.util.concurrent.atomic.AtomicReference

data class PendingAccessibilityReply(
    val text: String,
    val notificationTitle: String = "",
    val notificationText: String = "",
    val createdAt: Long = System.currentTimeMillis(),
    var qqWindowSeen: Boolean = false,
    var notificationShadeOpened: Boolean = false,
    var notificationClicked: Boolean = false,
    var inputFilled: Boolean = false,
    var fillAttempts: Int = 0,
    var sendAttempts: Int = 0
)

class QQAccessibilityReplyService : AccessibilityService() {
    companion object {
        private val pendingReply = AtomicReference<PendingAccessibilityReply?>()
        private val mainHandler = Handler(Looper.getMainLooper())
        @Volatile
        private var connected = false
        @Volatile
        private var lastStatus = "辅助功能发送服务未开启"
        @Volatile
        private var activeService: QQAccessibilityReplyService? = null

        fun isConnected(): Boolean = connected

        fun lastStatus(): String = lastStatus

        fun enqueueReply(
            text: String,
            notificationTitle: String = "",
            notificationText: String = ""
        ): Boolean {
            if (!connected) {
                lastStatus = "辅助功能发送服务未开启，无法兜底发送"
                return false
            }
            pendingReply.set(
                PendingAccessibilityReply(
                    text = text,
                    notificationTitle = notificationTitle,
                    notificationText = notificationText
                )
            )
            lastStatus = "已等待 QQ 聊天窗口出现，准备辅助发送"
            scheduleNotificationShadeFallback()
            return true
        }

        fun hasPendingReply(): Boolean = pendingReply.get() != null

        fun markNotificationOpenAttempt() {
            lastStatus = "已请求系统打开 QQ 通知，等待 QQ 窗口事件"
        }

        fun markNotificationOpenFailed(reason: String) {
            lastStatus = "打开 QQ 通知失败：$reason"
            openNotificationShadeNow()
        }

        private fun scheduleNotificationShadeFallback() {
            mainHandler.postDelayed({
                val pending = pendingReply.get() ?: return@postDelayed
                if (!pending.qqWindowSeen && !pending.inputFilled) {
                    openNotificationShadeNow()
                }
            }, 2500)
        }

        private fun openNotificationShadeNow() {
            val service = activeService
            if (service == null) {
                lastStatus = "辅助功能服务实例不可用，无法展开通知栏"
                return
            }
            val pending = pendingReply.get()
            if (pending != null) pending.notificationShadeOpened = true
            lastStatus = "PendingIntent 未进入 QQ，正在尝试展开通知栏点击 QQ 通知"
            service.performGlobalAction(GLOBAL_ACTION_NOTIFICATIONS)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        activeService = this
        connected = true
        lastStatus = "辅助功能发送服务已开启"
        serviceInfo = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS
            packageNames = arrayOf(
                "com.tencent.mobileqq",
                "com.tencent.tim",
                "com.tencent.minihd.qq",
                "com.android.systemui"
            )
            notificationTimeout = 100
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val pending = pendingReply.get() ?: return
        event?.packageName?.toString()?.let { packageName ->
            lastStatus = "辅助功能已收到窗口事件: $packageName"
            if (isQQPackage(packageName)) {
                pending.qqWindowSeen = true
            }
        }
        if (System.currentTimeMillis() - pending.createdAt > 15_000) {
            pendingReply.compareAndSet(pending, null)
            lastStatus = "辅助功能发送超时：没有识别到 QQ 输入框"
            return
        }
        val root = rootInActiveWindow
        if (root == null) {
            lastStatus = "辅助功能发送中：已打开 QQ，但暂未获取到窗口内容"
            return
        }
        if (!pending.qqWindowSeen && pending.notificationShadeOpened) {
            if (clickMatchingNotification(root, pending)) {
                pending.notificationClicked = true
                lastStatus = "已在通知栏点击匹配的 QQ 通知，等待进入聊天窗口"
                return
            }
            lastStatus = "通知栏已展开，但未找到匹配的 QQ 通知"
            return
        }
        if (!pending.qqWindowSeen) {
            lastStatus = "辅助功能等待 QQ 聊天窗口，当前窗口不是 QQ"
            return
        }
        if (!pending.inputFilled) {
            pending.fillAttempts++
            pending.inputFilled = fillInput(root, pending.text)
            if (!pending.inputFilled) {
                lastStatus = "辅助功能发送中：未找到 QQ 输入框，已尝试 ${pending.fillAttempts} 次"
                return
            }
            lastStatus = "辅助功能发送中：已填入回复，等待发送按钮"
        }

        pending.sendAttempts++
        if (clickSend(root)) {
            pendingReply.compareAndSet(pending, null)
            lastStatus = "辅助功能已尝试点击发送，正在返回 QQ Bot"
            scheduleReturnToBotApp()
        } else {
            lastStatus = "辅助功能发送中：未找到 QQ 发送按钮，已尝试 ${pending.sendAttempts} 次"
        }
    }

    override fun onInterrupt() {
        lastStatus = "辅助功能发送服务被系统中断"
    }

    override fun onDestroy() {
        connected = false
        activeService = null
        lastStatus = "辅助功能发送服务已关闭"
        super.onDestroy()
    }

    private fun isQQPackage(packageName: String): Boolean {
        return packageName == "com.tencent.mobileqq" ||
            packageName == "com.tencent.tim" ||
            packageName == "com.tencent.minihd.qq"
    }

    private fun clickMatchingNotification(
        root: AccessibilityNodeInfo,
        pending: PendingAccessibilityReply
    ): Boolean {
        val titleTokens = tokenize(pending.notificationTitle)
        val textTokens = tokenize(pending.notificationText)
        val candidates = mutableListOf<AccessibilityNodeInfo>()
        collectNodes(root, candidates) { node ->
            node.isVisibleToUser && nodeText(node).isNotBlank()
        }
        val match = candidates
            .firstOrNull { node ->
                val text = nodeTextWithParents(node).lowercase(Locale.ROOT)
                titleTokens.any { text.contains(it) } ||
                    textTokens.any { text.contains(it) } ||
                    text.contains("qq")
            }
            ?: return false
        val clickable = clickableParent(match)
            ?: match.takeIf { it.isClickable }
            ?: return false
        return clickable.performAction(AccessibilityNodeInfo.ACTION_CLICK)
    }

    private fun tokenize(value: String): List<String> {
        return value
            .lowercase(Locale.ROOT)
            .split(Regex("""\s+|[,，:：()\[\]【】@]+"""))
            .map { it.trim() }
            .filter { it.length >= 2 }
            .take(8)
    }

    private fun nodeText(node: AccessibilityNodeInfo): String {
        return listOfNotNull(
            node.text?.toString(),
            node.contentDescription?.toString()
        ).joinToString(" ")
    }

    private fun nodeTextWithParents(node: AccessibilityNodeInfo): String {
        val parts = mutableListOf<String>()
        var current: AccessibilityNodeInfo? = node
        var depth = 0
        while (current != null && depth < 4) {
            val text = nodeText(current)
            if (text.isNotBlank()) parts.add(text)
            current = current.parent
            depth++
        }
        return parts.joinToString(" ")
    }

    private fun fillInput(root: AccessibilityNodeInfo, text: String): Boolean {
        val candidates = mutableListOf<AccessibilityNodeInfo>()
        collectNodes(root, candidates) { node ->
            node.isEditable ||
                node.className?.contains("EditText", ignoreCase = true) == true ||
                node.viewIdResourceName?.lowercase(Locale.ROOT)?.let { id ->
                    id.contains("input") ||
                        id.contains("edit") ||
                        id.contains("aio") ||
                        id.contains("et")
                } == true
        }
        val input = candidates.lastOrNull { node ->
            node.isEnabled && node.isVisibleToUser
        } ?: candidates.lastOrNull() ?: return false
        val args = Bundle().apply {
            putCharSequence(
                AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                text
            )
        }
        if (input.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)) {
            return true
        }

        input.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
        clipboard?.setPrimaryClip(ClipData.newPlainText("QQ Bot 回复", text))
        return input.performAction(AccessibilityNodeInfo.ACTION_PASTE)
    }

    private fun clickSend(root: AccessibilityNodeInfo): Boolean {
        val candidates = mutableListOf<AccessibilityNodeInfo>()
        collectNodes(root, candidates) { node ->
            node.isVisibleToUser && looksLikeSendButton(node)
        }
        val sendNode = candidates.firstOrNull { it.isClickable && it.isEnabled }
            ?: candidates.firstOrNull()?.let { clickableParent(it) }
            ?: return false
        return sendNode.performAction(AccessibilityNodeInfo.ACTION_CLICK)
    }

    private fun looksLikeSendButton(node: AccessibilityNodeInfo): Boolean {
        val label = listOfNotNull(
            node.text?.toString(),
            node.contentDescription?.toString()
        ).joinToString(" ").lowercase(Locale.ROOT)
        if (label.contains("发送") ||
            label.contains("send") ||
            label.contains("发送消息") ||
            label.contains("发送按钮")
        ) {
            return true
        }

        val id = node.viewIdResourceName?.lowercase(Locale.ROOT) ?: ""
        return id.contains("send") ||
            id.contains("fun_btn") ||
            id.contains("send_btn") ||
            id.contains("input_send") ||
            id.endsWith(":id/fun_btn")
    }

    private fun collectNodes(
        node: AccessibilityNodeInfo?,
        output: MutableList<AccessibilityNodeInfo>,
        predicate: (AccessibilityNodeInfo) -> Boolean
    ) {
        if (node == null) return
        if (predicate(node)) output.add(node)
        for (i in 0 until node.childCount) {
            collectNodes(node.getChild(i), output, predicate)
        }
    }

    private fun clickableParent(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        var current: AccessibilityNodeInfo? = node
        while (current != null) {
            if (current.isClickable) return current
            current = current.parent
        }
        return null
    }

    private fun scheduleReturnToBotApp() {
        mainHandler.postDelayed({ returnToBotApp("第一次") }, 1200)
        mainHandler.postDelayed({ returnToBotApp("第二次") }, 2800)
    }

    private fun returnToBotApp(label: String) {
        try {
            val intent = Intent(this, ReturnToAppActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
            }
            startActivity(intent)
            lastStatus = "已尝试发送，并已第${label}拉起 QQ Bot"
        } catch (error: Exception) {
            try {
                val intent = packageManager.getLaunchIntentForPackage(packageName)
                    ?: Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_LAUNCHER)
                        setPackage(packageName)
                    }
                intent.addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
                startActivity(intent)
                lastStatus = "已尝试发送，并已第${label}返回 QQ Bot"
            } catch (fallbackError: Exception) {
                lastStatus =
                    "已尝试发送，但第${label}返回 QQ Bot 失败：${fallbackError.message ?: fallbackError.javaClass.simpleName}"
                performGlobalAction(GLOBAL_ACTION_BACK)
            }
        }
    }
}
