# 辅助材料（加分项）

本文档补充说明 QQ Bot Phone 的关键工程文件、核心代码思路、技术难点与解决方案，适合作为比赛提交材料的补充附件。

## 1. 关键工程文件

| 文件/模块 | 作用 |
|---|---|
| `lib/core/onebot/onebot_service.dart` | 负责内置 OneBot 风格服务、QQ 通知消息轮询、AI 回复触发与日志记录。 |
| `android/app/src/main/kotlin/com/example/qqbot_flutter/service/QQNotificationListenerService.kt` | Android 通知监听服务，用于捕捉 QQ/TIM 消息通知。 |
| `android/app/src/main/kotlin/com/example/qqbot_flutter/service/QQAccessibilityReplyService.kt` | Android 辅助发送服务，用于在快捷回复不可用时辅助输入和发送。 |
| `lib/ui/screens/config_screen.dart` | 机器人配置页面，提供手机一键方案、通知监听权限、辅助功能权限入口。 |
| `lib/ui/screens/home_screen.dart` | 首页状态展示，包括启动/停止、消息数量、AI 回复数量和连接状态。 |
| `lib/ui/screens/ai_config_screen.dart` | AI 配置页面，支持云端 API 和本地模型两种路线。 |
| `lib/ui/screens/model_screen.dart` | 模型管理页面，支持扫描、手动选择和推荐下载 GGUF 模型。 |
| `lib/ui/screens/chat_log_screen.dart` | 消息日志页面，用于查看捕捉消息、AI 回复和发送诊断信息。 |
| `android/app/src/main/AndroidManifest.xml` | 注册通知监听服务、辅助功能服务、权限和 Android 原生组件。 |
| `android/app/src/main/res/xml/qq_accessibility_reply_service.xml` | 配置辅助功能服务监听包名、事件类型和权限说明。 |

## 2. App 页面与配置说明

### 首页

![首页](images/home.jpg)

首页用于启动/停止机器人，并展示收到消息数、AI 回复数、运行模式、接收方式和通知状态。用户完成权限和 AI 配置后，回到首页点击「启动」即可开始监听 QQ 通知。

### 机器人配置

![机器人配置](images/bot-config.jpg)

推荐使用「手机一键」方案。该方案不需要填写服务器、不需要电脑，手机 QQ 保持登录后，打开通知监听权限和辅助功能发送权限即可。

内置 OneBot 本机地址：

```text
HTTP: http://127.0.0.1:5700
WebSocket: ws://127.0.0.1:8765/onebot/v11/ws
```

### AI 云端 API

![AI 云端 API](images/ai-cloud-api.jpg)

云端 API 支持多个服务商入口，包括 DeepSeek、OpenAI、硅基流动、Moonshot、小米 MiMo、StepFun 和智谱等。用户选择服务商、填写 API Key 后，可点击「获取可用模型」并选择模型。

### AI 本地模型

![AI 本地模型](images/ai-local-model.jpg)

本地模型页支持选择 GGUF 文件并测试本地对话。若 APK 未包含可用 llama.cpp Android 运行库，App 会显示明确诊断，避免误导用户。

### 模型管理

![模型管理](images/model-management.jpg)

模型管理页提供自动扫描、手动选择 GGUF 文件和推荐下载入口。推荐轻量模型如 Qwen2.5-1.5B-Instruct Q4_K_M，用于移动端本地推理探索。

### 消息日志

![消息日志](images/message-log.jpg)

日志页展示捕捉到的 QQ 消息、AI 回复、发送状态和错误诊断。它是排查权限、模型配置和自动回复链路的重要页面。

## 3. 关键代码片段

### 3.1 QQ 通知监听与消息提取

项目通过 Android `NotificationListenerService` 捕捉 QQ/TIM 通知，并从通知标题、正文、`MessagingStyle` 等结构中提取真实消息内容。

```kotlin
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
```

### 3.2 通知快捷回复优先策略

当 QQ 通知支持系统快捷回复时，项目优先使用 `RemoteInput` 发送回复，减少对界面自动化的依赖。

```kotlin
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
```

### 3.3 辅助发送服务兜底

当通知快捷回复不可用时，项目通过辅助功能服务等待 QQ 聊天窗口出现，自动定位输入框并写入 AI 回复。

```kotlin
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
```

## 4. 技术难点与解决方案

### 难点 1：QQ 消息无法直接通过公开 API 获取

QQ 并不提供普通移动端应用可直接读取聊天消息的公开 API，因此项目不能像服务端机器人一样直接订阅消息流。

解决方案：

- 使用 Android 通知监听服务捕捉 QQ/TIM 通知。
- 解析通知中的标题、正文、多行文本和 MessagingStyle 结构。
- 过滤摘要通知，尽量保留真实消息内容。
- 将通知消息转换为 OneBot 风格事件，方便后续处理。

### 难点 2：不同 QQ 通知形态差异大

QQ 私聊、群聊、@消息、多条消息通知的字段结构并不完全一致，有些通知有快捷回复，有些没有。

解决方案：

- 对 `EXTRA_TEXT`、`EXTRA_BIG_TEXT`、`EXTRA_TEXT_LINES`、`EXTRA_MESSAGES` 等字段做多层提取。
- 对“x 条新消息”等摘要内容进行过滤。
- 为每条消息记录 `canReply` 和 `debugReason`，帮助用户判断当前链路状态。
- 优先走 `RemoteInput`，不可用时进入辅助发送兜底。

### 难点 3：自动回复动作受 Android 系统限制

Android 对后台启动、通知权限、无障碍权限有严格限制，应用无法像 PC 程序一样任意控制 QQ。

解决方案：

- App 内提供权限检查和引导入口。
- 使用通知快捷回复作为优先路径。
- 使用辅助功能服务作为兜底路径。
- 在首页和日志页展示通知监听、辅助发送、AI 生成和发送状态。
- 不隐瞒失败原因，而是向用户展示具体诊断信息。

### 难点 4：多模型接入配置复杂

不同 AI 厂商的 API 地址、模型名称、鉴权方式不同，普通用户不容易正确配置。

解决方案：

- 抽象统一 AI Provider 接口。
- 支持填写 API Key 后获取模型列表。
- 支持用户选择模型，而不是手动输入复杂模型 ID。
- 预留通义千问、Step、智谱、小米 MiMo 等多厂商接入能力。
- 保留 OpenAI-compatible 接口，增强扩展性。

### 难点 5：本地模型端侧运行门槛高

端侧本地模型需要处理模型文件扫描、运行库检测、内存占用、推理速度和崩溃保护。

解决方案：

- 支持扫描本地 GGUF 模型文件。
- 在 App 内展示模型路径、模型状态和测试入口。
- 优先适配 Qwen2.5 0.5B / 1.5B 等轻量模型。
- 计划通过 llama.cpp / GGML 推理框架完成 Android NDK 端侧适配。
- 对缺少运行库等情况给出明确提示，避免“假装可用”。

## 5. 补充说明

当前项目处于移动端 AI Bot 原型验证阶段，重点验证以下能力：

- 手机端捕捉 QQ/TIM 消息通知。
- 将 QQ 消息转为统一事件。
- 调用 AI 模型生成回复。
- 尝试通过系统快捷回复或辅助发送完成 QQ 回复。
- 在 App 内展示配置、权限、模型和运行日志。
- 探索本地 GGUF 模型在 Android 端的可用性。

由于 Android 系统权限、QQ 版本差异和通知形态差异较大，自动回复链路在不同手机上的稳定性仍需持续优化。但从产品方向上，该项目验证了“端侧智能体 + 即时通讯场景 + 多模型推理”的可行性，具备继续完善为移动端个人 AI Agent 平台的潜力。
