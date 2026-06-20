package com.example.qqbot_flutter.service

import android.app.Notification
import android.app.PendingIntent
import android.app.PendingIntent.CanceledException
import android.app.RemoteInput
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue

data class QQNotificationMessage(
    val id: String,
    val title: String,
    val text: String,
    val packageName: String,
    val canReply: Boolean,
    val debugReason: String,
    val postedAt: Long
)

class QQNotificationListenerService : NotificationListenerService() {
    companion object {
        private val messages = ConcurrentLinkedQueue<QQNotificationMessage>()
        private val replyActions = ConcurrentHashMap<String, Pair<Notification.Action, String>>()
        private val contentIntents = ConcurrentHashMap<String, PendingIntent>()
        private val notifications = ConcurrentHashMap<String, QQNotificationMessage>()

        fun drainMessages(): List<Map<String, Any>> {
            val result = mutableListOf<Map<String, Any>>()
            while (true) {
                val item = messages.poll() ?: break
                result.add(
                    mapOf(
                        "id" to item.id,
                        "title" to item.title,
                        "text" to item.text,
                        "packageName" to item.packageName,
                        "canReply" to item.canReply,
                        "debugReason" to item.debugReason,
                        "postedAt" to item.postedAt
                    )
                )
            }
            return result
        }

        fun reply(id: String, message: String): Boolean {
            val actionEntry = replyActions[id]
            if (actionEntry != null) {
                val (action, packageName) = actionEntry
                val remoteInputs = action.remoteInputs
                if (remoteInputs != null) {
                    val intent = Intent()
                    val bundle = Bundle()
                    remoteInputs.forEach { input ->
                        bundle.putCharSequence(input.resultKey, message)
                    }
                    RemoteInput.addResultsToIntent(remoteInputs, intent, bundle)
                    action.actionIntent.send(null, 0, intent)
                    return packageName.isNotBlank()
                }
            }

            val notification = notifications[id]
            val queued = QQAccessibilityReplyService.enqueueReply(
                text = message,
                notificationTitle = notification?.title.orEmpty(),
                notificationText = notification?.text.orEmpty()
            )
            if (!queued) return false
            val pendingIntent = contentIntents[id] ?: return false
            return try {
                QQAccessibilityReplyService.markNotificationOpenAttempt()
                pendingIntent.send()
                true
            } catch (error: CanceledException) {
                QQAccessibilityReplyService.markNotificationOpenFailed(
                    error.message ?: "通知 PendingIntent 已失效"
                )
                false
            } catch (error: Exception) {
                QQAccessibilityReplyService.markNotificationOpenFailed(
                    error.message ?: error.javaClass.simpleName
                )
                false
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (!isQQPackage(sbn.packageName)) return

        val notification = sbn.notification ?: return
        val extras = notification.extras
        val title = extractTitle(extras)
        val text = extractMessageText(notification, extras)
        if (text.isBlank()) return
        if (looksLikeSummaryNotification(text, extras)) return

        val id = "${sbn.packageName}:${sbn.id}:${sbn.postTime}"
        val replyAction = findReplyAction(notification)
        if (replyAction != null) {
            replyActions[id] = replyAction to sbn.packageName
        }
        notification.contentIntent?.let { contentIntents[id] = it }
        val message = QQNotificationMessage(
                id = id,
                title = title,
                text = text,
                packageName = sbn.packageName,
                canReply = replyAction != null,
                debugReason = if (replyAction != null) {
                    "已捕捉到 QQ 通知，通知支持快捷回复"
                } else {
                    "已捕捉到 QQ 通知，但这条通知没有快捷回复按钮"
                },
                postedAt = sbn.postTime
            )
        notifications[id] = message
        messages.add(message)
    }

    private fun isQQPackage(packageName: String): Boolean {
        return packageName == "com.tencent.mobileqq" ||
            packageName == "com.tencent.tim" ||
            packageName == "com.tencent.minihd.qq"
    }

    private fun findReplyAction(notification: Notification): Notification.Action? {
        return notification.actions?.firstOrNull { action ->
            action.remoteInputs?.isNotEmpty() == true &&
                action.actionIntent != null
        }
    }

    private fun looksLikeSummaryNotification(text: String, extras: Bundle): Boolean {
        val hasTextLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.isNotEmpty() == true
        if (hasTextLines) return false
        return Regex("""\d+\s*条新消息""").containsMatchIn(text) ||
            Regex("""\(\s*\d+\s*条新消息\s*\)""").containsMatchIn(text)
    }

    private fun extractTitle(extras: Bundle): String {
        val conversationTitle = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()
        } else {
            null
        }
        return firstNonBlank(
            conversationTitle,
            extras.getCharSequence(Notification.EXTRA_TITLE)?.toString(),
            extras.getCharSequence(Notification.EXTRA_TITLE_BIG)?.toString()
        )
    }

    private fun extractMessageText(notification: Notification, extras: Bundle): String {
        val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.mapNotNull { it?.toString()?.trim() }
            ?.filter { it.isNotBlank() }
            ?.joinToString("\n")

        val messagingText = extractMessagingStyleText(extras)

        return firstNonBlank(
            messagingText,
            textLines,
            extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString(),
            extras.getCharSequence(Notification.EXTRA_TEXT)?.toString(),
            extras.getCharSequence(Notification.EXTRA_SUMMARY_TEXT)?.toString(),
            notification.tickerText?.toString()
        )
    }

    private fun extractMessagingStyleText(extras: Bundle): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return null
        val messages = extras.getParcelableArray(Notification.EXTRA_MESSAGES) ?: return null
        return messages.mapNotNull { parcelable ->
            val bundle = parcelable as? Bundle ?: return@mapNotNull null
            bundle.getCharSequence("text")?.toString()?.trim()
        }.filter { it.isNotBlank() }.joinToString("\n").ifBlank { null }
    }

    private fun firstNonBlank(vararg values: String?): String {
        return values.firstOrNull { !it.isNullOrBlank() }?.trim().orEmpty()
    }
}
