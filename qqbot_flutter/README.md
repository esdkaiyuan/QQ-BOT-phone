# QQ Bot Phone

一个运行在 Android 手机端的 QQ AI 自动回复助手。项目目标是尽量不依赖 PC 或服务器，在手机本机完成 QQ 通知捕捉、AI 回复生成、快捷回复/辅助发送和运行日志展示。

> 当前项目是移动端 AI Bot 原型，重点验证“端侧消息感知 + 大模型回复 + 自动发送”的闭环。不同手机系统、QQ 版本和通知样式可能影响自动发送稳定性，建议使用测试 QQ 号体验。

## 核心功能

- 手机本机模式：无需 PC 或服务器，App 内置本地 OneBot 风格事件服务。
- QQ/TIM 通知捕捉：通过 Android 通知监听获取 QQ 消息通知。
- AI 自动回复：支持云端 API 和本地模型两种配置方向。
- 多厂商模型：支持 OpenAI 兼容接口，并预留 DeepSeek、OpenAI、硅基流动、Moonshot、小米 MiMo、StepFun、智谱等入口。
- 本地 GGUF 模型：支持手动选择 GGUF 文件、模型扫描入口和本地对话测试入口。
- 权限引导：App 内提供通知监听权限、辅助功能发送权限的快捷入口。
- 消息日志：展示 QQ 消息、AI 回复和诊断状态。

## 页面预览

| 首页 | 机器人配置 |
|---|---|
| ![首页](docs/images/home.jpg) | ![机器人配置](docs/images/bot-config.jpg) |

| AI 云端 API | AI 本地模型 |
|---|---|
| ![AI 云端 API](docs/images/ai-cloud-api.jpg) | ![AI 本地模型](docs/images/ai-local-model.jpg) |

| 模型管理 | 消息日志 |
|---|---|
| ![模型管理](docs/images/model-management.jpg) | ![消息日志](docs/images/message-log.jpg) |

## 快速开始

1. 在手机上安装 APK。
2. 确保手机 QQ 已登录，并开启 QQ 消息通知。
3. 打开 QQ Bot App，进入「配置」页。
4. 选择「手机一键」方案。
5. 点击「打开通知监听权限」，授权 `QQ Bot 通知监听`。
6. 点击「打开辅助功能发送权限」，授权 `QQ Bot 辅助发送`。
7. 进入「AI」页，选择云端 API 或本地模型。
8. 回到首页点击「启动」。
9. 在 QQ 群里 @机器人，查看「日志」页是否捕捉到消息和 AI 回复。

更详细配置请看：[配置说明](docs/CONFIGURATION.md)。

## 配置方式

### 推荐：手机一键方案

适合大多数用户。手机 QQ 保持登录，打开通知权限和辅助功能权限后，回首页启动即可。

该模式下内置 OneBot 会在手机本机运行：

- HTTP: `http://127.0.0.1:5700`
- WebSocket: `ws://127.0.0.1:8765/onebot/v11/ws`

普通用户不需要手动填写这些地址。

### AI 云端 API

进入「AI」页，选择「云端 API」：

1. 选择服务商，例如 StepFun、智谱、小米 MiMo、DeepSeek、OpenAI、硅基流动等。
2. 填写 API Key。
3. 点击「获取可用模型」。
4. 在「模型选择」里选择模型，例如 `step-3.7-flash`。
5. 保存后回首页启动机器人。

### AI 本地模型

进入「模型」页或「AI」页选择「本地模型」：

1. 下载或准备 `.gguf` 格式模型。
2. 点击「手动选择 GGUF 文件」。
3. 在「AI」页切换到「本地模型」。
4. 确认已选择本地 GGUF 模型。
5. 点击「测试本地对话」验证模型状态。

说明：真正端侧推理需要 APK 内包含可用的 llama.cpp Android 原生运行库。若运行库缺失，App 会给出明确诊断提示。

## 工程结构

```text
qqbot_flutter/
├── android/                         # Android 原生通知监听、辅助服务和权限配置
├── lib/
│   ├── core/
│   │   ├── ai/                       # AI Provider、云端/本地模型抽象
│   │   ├── onebot/                   # 内置 OneBot 风格服务与消息事件
│   │   └── message/                  # 消息路由、过滤和上下文
│   └── ui/screens/                   # 首页、配置、AI、模型、日志页面
├── docs/
│   ├── CONFIGURATION.md              # 配置说明
│   └── images/                       # App 页面截图
├── test/                             # 回归测试
└── tools/                            # 文档生成脚本
```

## 本地开发

```bash
cd qqbot_flutter
flutter pub get
flutter test
flutter build apk --debug
```

当前 debug APK 输出路径：

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## 注意事项

- 建议使用测试 QQ 号，不建议直接使用重要主号。
- 自动回复依赖 Android 通知权限、辅助功能权限、QQ 通知样式和系统后台策略。
- API Key 仅用于本地调用配置，请勿提交到仓库。
- `.gguf` 模型文件体积较大，不应提交到 GitHub。

## 参赛材料

项目内已包含创意方案文档和辅助材料草稿，可用于比赛申报：

- `阿里比赛_端侧QQ智能自动回复助手_创意方案文档_优化版.docx`
- `docs/CONFIGURATION.md`

## License

MIT
