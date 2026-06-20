# QQ Bot Flutter Framework — 架构设计文档

> **版本**: v1.0 设计稿  
> **日期**: 2026-06-19  
> **协议**: OneBot 11（go-cqhttp）  
> **平台**: Android / iOS  
> **AI 接入**: 云端 API + 本地 PocketPal (GGUF)

---

## 一、总体架构

```
┌───────────────────────────────────────────────────────┐
│                     Flutter App                        │
│  ┌─────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │   UI Layer  │  │  Service     │  │  Data Layer  │ │
│  │  (Screens)  │  │  Layer       │  │  (Provider/  │ │
│  │             │  │  (Background) │  │   Hive/Sqfl) │ │
│  └─────────────┘  └──────┬───────┘  └──────────────┘ │
│                         │                             │
│  ┌──────────────────────┼──────────────────────────┐ │
│  │              Core Layer (纯 Dart)                │ │
│  │  ┌────────────┐  ┌───────────┐  ┌────────────┐  │ │
│  │  │OneBot Client│  │ LLM Engine │  │ Msg Router │  │ │
│  │  │ (WebSocket) │  │ (FFI+Dart) │  │ (@filter)  │  │ │
│  │  └──────┬─────┘  └─────┬─────┘  └─────┬──────┘  │ │
│  │         │              │               │         │ │
│  │  ┌──────┴─────────────┴───────────────┴──────┐  │ │
│  │  │           AI Provider Interface            │  │ │
│  │  │   ┌─────────────┐    ┌───────────────┐    │  │ │
│  │  │   │ CloudAI     │    │ LocalAI       │    │  │ │
│  │  │   │ Provider    │    │ Provider      │    │  │ │
│  │  │   │ (HTTP API)  │    │ (llama.cpp    │    │  │ │
│  │  │   │             │    │  FFI bindings) │    │  │ │
│  │  │   └─────────────┘    └───────────────┘    │  │ │
│  │  └──────────────────────────────────────────┘  │ │
│  └────────────────────────────────────────────────┘ │
│                         │ FFI                        │
│  ┌──────────────────────▼──────────────────────────┐ │
│  │              Native Layer (FFI)                  │ │
│  │  ┌─────────────────┐  ┌─────────────────────┐  │ │
│  │  │ Android:        │  │ iOS:                 │  │ │
│  │  │ llama-android   │  │ llama.cpp (iOS      │  │ │
│  │  │ (JNI/.so)       │  │  framework)         │  │ │
│  │  └─────────────────┘  └─────────────────────┘  │ │
│  └────────────────────────────────────────────────┘ │
└───────────────────────────────────────────────────────┘
                         │ OneBot WebSocket
                         ▼
              ┌─────────────────────┐
              │   go-cqhttp         │
              │   (需独立部署)      │
              │   HTTP :5700        │
              │   WS   :ws://host   │
              └─────────┬───────────┘
                        │ QQ协议
                        ▼
                  ┌─────────────┐
                  │    QQ 服务器  │
                  └─────────────┘
```

---

## 二、模块详细设计

### 2.1 模块依赖图

```
onebot_client   ←── go-cqhttp (反向WebSocket)
      │
      ▼
msg_router     ←── 过滤 @机器人 的消息，维护上下文
      │
      ▼
ai_orchestrator ←── 管理AI Provider的选择与切换
      │
      ├──→ cloud_ai_provider    (OpenAI/DeepSeek/其他兼容API)
      └──→ local_ai_provider    (GGUF → llama.cpp FFI)
```

### 2.2 模块职责

| 模块 | 职责 |
|------|------|
| `onebot_client` | 连接 go-cqhttp，收发 OneBot 事件，封装消息 API |
| `msg_router` | 过滤 @机器人 的消息，管理会话上下文，生成 prompt |
| `ai_orchestrator` | 根据用户配置选择合适的 AI Provider，统一接口 |
| `cloud_ai_provider` | 调用云端 LLM API（URL + Key + 模型），SSE 流式输出 |
| `local_ai_provider` | 通过 FFI 调用 llama.cpp，加载 GGUF 模型文件，本地推理 |
| `config_store` | 持久化配置：go-cqhttp 地址、AI 配置、模型路径、回复模板 |
| `bot_service` | Android foreground service / iOS background task，保持运行 |

---

## 三、核心协议：OneBot 11（go-cqhttp）

### 3.1 通信方式

采用 **反向 WebSocket** 模式，由 go-cqhttp 主动推送事件到 Flutter 应用：

```
go-cqhttp (反向WebSocket, 端口可配置, 如 ws://192.168.x.x:8765)
       │  推送事件
       ▼
Flutter App: OneBot WebSocket Client
       │  发送API请求
       ▼
go-cqhttp API (HTTP, 端口可配置, 如 http://192.168.x.x:5700)
```

**选择理由**：
- 反向 WebSocket 不需要手机有公网 IP
- 移动端网络 NAT 友好
- go-cqhttp 在电脑/服务器上运行，手机 App 负责配置和消息展示

### 3.2 关键事件

| 事件 | OneBot 事件名 | 说明 |
|------|--------------|------|
| 接收消息 | `message` | 所有消息 |
| 群 @消息 | `message.group` + `message` 段含 CQ码 `[CQ:at,qq=机器人QQ]` | 触发 AI 回复 |
| 私聊消息 | `message.private` | 可选择是否响应 |

### 3.3 关键 API

| API | 用途 |
|-----|------|
| `send_group_msg` | 发送群消息 |
| `send_private_msg` | 发送私聊消息 |
| `get_group_member_info` | 获取群成员信息（昵称等） |
| `delete_msg` | 撤回消息 |
| `set_group_leave` | 退群 |

---

## 四、本地 AI 引擎（PocketPal / GGUF）

### 4.1 方案选型

```
方案对比:

┌──────────────┬────────────────┬────────────────┐
│  方案         │ 优点            │ 缺点            │
├──────────────┼────────────────┼────────────────┤
│ llama.cpp    │ 最成熟的GGUF   │ 需要编译ARM     │
│ FFI (推荐)   │ 推理速度快      │ 构建复杂         │
│              │ 支持量化模型    │ 包体积增大       │
├──────────────┼────────────────┼────────────────┤
│ pure-dart    │ 纯Dart, 构建    │ 推理速度慢       │
│ (dart_mlkit) │ 简单            │ 模型支持有限     │
├──────────────┼────────────────┼────────────────┤
│ 调用本地API  │ 实现简单        │ 需要额外进程     │
│ (localhost)  │ 不增加包体积    │ 进程管理麻烦     │
└──────────────┴────────────────┴────────────────┘

决策: FFI + llama.cpp (Android .so / iOS .a)
```

### 4.2 FFI 接口设计

```dart
// lib/ai/local_ai_provider.dart

abstract class LocalAIProvider {
  /// 加载 GGUF 模型文件
  Future<void> loadModel(String modelPath, {String? systemPrompt});

  /// 流式生成回复 (stream callback)
  Future<void> generate(String prompt, {
    required void Function(String token) onToken,
    int maxTokens = 512,
    double temperature = 0.7,
    int? topK,
    double? topP,
  });

  /// 释放模型，释放内存
  Future<void> unloadModel();

  /// 获取当前加载的模型信息
  ModelInfo? get currentModel;

  /// 是否已加载
  bool get isLoaded;
}

class ModelInfo {
  final String name;
  final int parameterCount;  // 参数量
  final int contextLength;   // 上下文长度
  final String quantization; // 量化方式 (Q4_K_M, Q5_K_S, etc.)
}
```

### 4.3 FFI 层结构

```
lib/ai/native/
├── llama_ffi.dart          # Dart FFI 声明
├── llama_bindings_generated.dart  # ffigen 生成
├── bindings/
│   ├── android/
│   │   ├── arm64-v8a/
│   │   │   └── libllama.so     # 编译好的 llama.cpp
│   │   └── armeabi-v7a/
│   │       └── libllama.so
│   └── ios/
│       ├── arm64/
│       │   └── libllama.a
│       └── ios-arm64_x86_64-simulator/
│           └── libllama.a
└── model_loader/
    ├── gguf_parser.dart    # 纯Dart解析GGUF文件头
    └── model_validator.dart # 校验模型文件完整性
```

### 4.4 推荐 GGUF 模型（移动端友好）

| 模型 | 大小 (Q4_K_M) | 适用场景 | 推荐度 |
|------|--------------|---------|--------|
| Llama-3.2-1B | ~0.7 GB | 轻量对话 | ★★★★ |
| Qwen2.5-1.5B-Instruct | ~1.0 GB | 中文对话 | ★★★★★ |
| Phi-3.5-mini-instruct | ~2.0 GB | 高质量英文 | ★★★★ |
| Gemma-2-2B-it | ~1.5 GB | 多语言平衡 | ★★★★ |

---

## 五、云端 AI 配置界面设计

```
┌─────────────────────────────────────┐
│          AI 配置页面                  │
├─────────────────────────────────────┤
│  AI 来源:  [云端 API ▼] [本地模型]   │
├─────────────────────────────────────┤
│  云端 API 配置:                      │
│  ┌─────────────────────────────────┐│
│  │ API URL                          ││
│  │ https://api.deepseek.com/       ││
│  └─────────────────────────────────┘│
│  ┌─────────────────────────────────┐│
│  │ API Key                          ││
│  │ sk-••••••••••••••••              ││
│  └─────────────────────────────────┘│
│  ┌─────────────────────────────────┐│
│  │ 模型选择                         ││
│  │ deepseek-chat ▼                  ││
│  └─────────────────────────────────┘│
│  ┌─────────────────────────────────┐│
│  │ System Prompt (可选)             ││
│  │ 你是一个QQ群聊助手...            ││
│  └─────────────────────────────────┘│
└─────────────────────────────────────┘
```

预设 API 端点：
- DeepSeek: `https://api.deepseek.com/v1/chat/completions`
- OpenAI: `https://api.openai.com/v1/chat/completions`
- 硅基流动: `https://api.siliconflow.cn/v1/chat/completions`
- 自定义: 用户输入

---

## 六、消息处理流程

```
收到 OneBot 事件
       │
       ▼
  ┌────────────┐    否    ┌──────────────┐
  │ 是否为群消息? │────────→│  忽略         │
  └──────┬─────┘          └──────────────┘
         │ 是
         ▼
  ┌────────────┐    否    ┌──────────────┐
  │ 是否 @了   │────────→│  忽略         │
  │ 机器人?    │          └──────────────┘
  └──────┬─────┘
         │ 是
         ▼
  ┌────────────┐
  │ 提取纯文本  │ ← 去掉 CQ 码、@信息
  │ 内容        │
  └──────┬─────┘
         │
         ▼
  ┌────────────┐
  │ 构建 Prompt │ ← 系统提示词 + 历史上下文 + 当前消息
  └──────┬─────┘
         │
         ▼
  ┌────────────┐
  │ AI 生成回复  │ ← Cloud 或 Local Provider
  └──────┬─────┘
         │
         ▼
  ┌────────────┐
  │ 发送回复消息  │ ← send_group_msg API
  └────────────┘
```

---

## 七、项目结构

```
qqbot_flutter/
├── android/                        # Android 原生配置
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── jniLibs/            # 预编译 .so 文件
│   │   │   │   └── arm64-v8a/
│   │   │   │       └── libllama.so
│   │   │   └── AndroidManifest.xml # Foreground Service 声明
│   │   └── build.gradle
│   └── CMakeLists.txt              # FFI 编译脚本
│
├── ios/                            # iOS 原生配置
│   ├── Runner/
│   │   ├── Frameworks/             # 预编译 .a / .framework
│   │   └── Info.plist              # Background Modes
│   └── Podfile
│
├── lib/
│   ├── main.dart                   # 入口
│   │
│   ├── app/                        # App 配置与路由
│   │   ├── app.dart
│   │   └── routes.dart
│   │
│   ├── ui/                         # 界面层
│   │   ├── screens/
│   │   │   ├── home_screen.dart           # 首页/控制面板
│   │   │   ├── config_screen.dart         # 机器人配置
│   │   │   ├── ai_config_screen.dart      # AI 提供商配置
│   │   │   ├── model_manager_screen.dart  # 本地模型管理
│   │   │   ├── chat_log_screen.dart       # 消息日志
│   │   │   └── settings_screen.dart       # 设置
│   │   ├── widgets/
│   │   │   ├── connection_status_card.dart
│   │   │   ├── ai_provider_selector.dart
│   │   │   ├── message_log_tile.dart
│   │   │   └── model_card.dart
│   │   └── theme/
│   │       └── app_theme.dart
│   │
│   ├── core/                       # 核心业务逻辑
│   │   ├── onebot/
│   │   │   ├── onebot_client.dart        # WebSocket 客户端
│   │   │   ├── onebot_api.dart           # API 调用封装
│   │   │   ├── models/
│   │   │   │   ├── onebot_event.dart     # OneBot 事件模型
│   │   │   │   ├── onebot_message.dart   # 消息段模型
│   │   │   │   └── onebot_user.dart      # 用户信息模型
│   │   │   └── converters/
│   │   │       └── cqcode_parser.dart    # CQ码解析
│   │   │
│   │   ├── ai/
│   │   │   ├── ai_orchestrator.dart      # AI 编排器
│   │   │   ├── ai_provider.dart          # Provider 抽象接口
│   │   │   ├── cloud_ai_provider.dart    # 云端 API Provider
│   │   │   ├── local_ai_provider.dart    # 本地 GGUF Provider
│   │   │   ├── prompt_builder.dart       # Prompt 构建器
│   │   │   └── models/
│   │   │       ├── ai_config.dart        # AI 配置模型
│   │   │       ├── chat_message.dart     # 对话消息模型
│   │   │       └── model_info.dart       # 模型信息
│   │   │
│   │   └── message/
│   │       ├── msg_router.dart           # 消息路由
│   │       ├── message_filter.dart       # @过滤
│   │       ├── context_manager.dart      # 会话上下文管理
│   │       └── reply_formatter.dart      # 回复格式化
│   │
│   ├── native/                     # FFI 与原生交互
│   │   ├── llama_ffi.dart                  # FFI 声明
│   │   ├── llama_bindings_generated.dart   # 生成绑定
│   │   └── gguf/
│   │       ├── gguf_reader.dart     # GGUF 文件解析
│   │       ├── model_validator.dart # 模型验证
│   │       └── tensor_info.dart     # 张量信息
│   │
│   └── data/                       # 数据层
│       ├── storage/
│       │   ├── config_store.dart    # 配置持久化 (Hive)
│       │   └── chat_history_store.dart # 聊天记录
│       └── models/
│           ├── bot_config.dart      # 机器人配置
│           └── preset_model.dart    # 预设模型信息
│
├── assets/
│   ├── models/                     # 本地模型文件目录 (用户下载)
│   ├── presets/                    # 预设模型列表 (JSON)
│   │   └── available_models.json
│   └── icons/
│
├── test/
│   ├── cqcode_parser_test.dart
│   ├── prompt_builder_test.dart
│   └── gguf_reader_test.dart
│
├── pubspec.yaml
├── analysis_options.yaml
├── CMakeLists.txt                  # llama.cpp 编译配置
├── build_llama.sh                  # 编译脚本
└── README.md
```

---

## 八、依赖清单

### pubspec.yaml 核心依赖

```yaml
dependencies:
  # UI
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.0       # 状态管理
  go_router: ^14.0.0             # 路由

  # 网络
  web_socket_channel: ^2.4.0     # WebSocket (OneBot)
  http: ^1.2.0                   # HTTP API 调用
  dio: ^5.4.0                    # 更强大的 HTTP 客户端 (支持流式)

  # 本地存储
  hive: ^2.2.3                   # 轻量 NoSQL 存储
  hive_flutter: ^1.1.0
  path_provider: ^2.1.2          # 文件路径

  # FFI
  ffi: ^2.1.2                    # Dart FFI

  # 工具
  uuid: ^4.3.3
  crypto: ^3.0.3
  intl: ^0.19.0
  file_picker: ^6.1.1            # 选择本地模型文件
  permission_handler: ^11.3.0    # 运行时权限
  flutter_local_notifications: ^17.0.0

  # 服务
  flutter_foreground_task: ^6.1.2  # Android 前台服务
  flutter_background_service: ^5.0.0 # iOS 后台任务

dev_dependencies:
  flutter_test:
    sdk: flutter
  ffigen: ^9.0.0                 # FFI 绑定生成
  build_runner: ^2.4.7
  hive_generator: ^2.0.1
  mockito: ^5.4.4
```

---

## 九、实现路线图

### Phase 1: 骨架搭建（Week 1-2）

```
□ 创建 Flutter 项目，配置 Android/iOS 基础环境
□ 搭建基本路由和页面框架
□ 配置 Hive 存储和配置管理
□ 完成 go-cqhttp 基础连接 (WebSocket)
```

### Phase 2: OneBot 通信（Week 3-4）

```
□ 实现 OneBot WebSocket 客户端
□ 解析 OneBot 事件 (message.group, message.private)
□ 实现 CQ 码解析 (提取 @ 信息、纯文本)
□ 封装 OneBot API (send_group_msg, get_group_member_info)
□ 添加消息日志页面
```

### Phase 3: AI 云端接入（Week 5-6）

```
□ 定义 AI Provider 抽象接口
□ 实现 CloudAIProvider (OpenAI 兼容 API)
□ 实现 SSE 流式输出
□ AI 配置页面 (URL + Key + 模型选择)
□ 实现 Prompt Builder (系统提示词 + 上下文)
□ 消息过滤 (@机器人)
□ 完整的消息处理链路 (接收→过滤→AI→回复)
```

### Phase 4: 本地模型（Week 7-10）

```
□ 编译 llama.cpp for Android (arm64-v8a) 和 iOS (arm64)
□ 编写 FFI 绑定代码
□ 实现 GGUF 文件解析器 (纯Dart)
□ 实现 LocalAIProvider (load → generate → unload)
□ 模型管理页面 (选择、下载、删除、查看信息)
□ 内存管理与 OOM 处理
```

### Phase 5: 优化与发布（Week 11-12）

```
□ Android 前台 Service (保持后台运行)
□ iOS Background Task
□ 权限管理
□ 错误处理与日志
□ UI 打磨
□ 测试与调试
□ 打包发布
```

---

## 十、关键技术点详解

### 10.1 OneBot 反向 WebSocket 实现

```dart
// 核心连接逻辑示意
class OneBotClient {
  late WebSocketChannel _channel;
  final StreamController<OneBotEvent> _eventController;

  Future<void> connect(String wsUrl) async {
    _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
    _channel.stream.listen(
      _onMessage,
      onError: _onError,
      onDone: _onClose,
    );
  }

  void _onMessage(dynamic data) {
    final json = jsonDecode(data);
    final event = OneBotEvent.fromJson(json);
    _eventController.add(event);
  }

  // 发送 API 请求
  Future<ApiResponse> call(String action, Map<String, dynamic> params) async {
    final response = await http.post(
      Uri.parse('$_apiBaseUrl/$action'),
      body: jsonEncode(params),
    );
    return ApiResponse.fromJson(jsonDecode(response.body));
  }
}
```

### 10.2 本地模型推理 FFI

```dart
// FFI 函数声明示意
class LlamaFFI {
  late DynamicLibrary _lib;

  // 初始化
  late Pointer< llama_context > Function(int32_t, int32_t) llama_init;
  // 加载模型
  late Pointer< llama_model > Function(Pointer<Utf8>) llama_load_model;
  // 生成
  late int32_t Function(Pointer< llama_context >, Pointer< llama_model >,
                        Pointer<Utf8>, Pointer<Utf8>, int32_t) llama_generate;
  // 释放
  late void Function(Pointer< llama_model >) llama_free_model;
  late void Function(Pointer< llama_context >) llama_free_context;
}
```

### 10.3 go-cqhttp 部署方式

```
推荐部署方案:

方案 A: 同一局域网
  PC/服务器 部署 go-cqhttp
  手机 App 连接 PC 的 IP 地址
  go-cqhttp 反向 WebSocket 指向手机 IP:port

方案 B: 云端服务器
  云服务器部署 go-cqhttp
  手机 App 通过公网域名连接
  (需注意 go-cqhttp 的登录验证)

go-cqhttp 配置示例 (config.yml):

servers:
  - http:
      host: 0.0.0.0
      port: 5700
  - ws:
      host: 0.0.0.0
      port: 8765
      middlewares:
        <<: *default
      post:   # 反向 WebSocket
        - url: 'ws://手机IP:端口/onebot/v11/ws'  # App 监听此地址

account:
  uin: 你的QQ号
  password: ''  # 留空则扫码登录
  encrypt: false
  status: 0
  relogin:
    delay: 3
    interval: 0
    max_times: 0
```

---

## 十一、注意事项

### 11.1 合规

- **QQ 协议风险**：go-cqhttp 基于逆向协议，存在封号风险。建议：
  - 不要高频调用 API
  - 避免在大型群中使用
  - 推荐使用测试小号
  
- **AI API 安全**：用户的 API Key 仅存储在本地 (Hive 加密)，不会上传到任何服务器

### 11.2 性能

- 本地 GGUF 模型建议 1B-3B 参数，量化到 Q4_K_M
- 回复生成使用流式输出，避免用户等待
- Android 推荐内存 6GB+，iOS 推荐 4GB+

### 11.3 构建

- llama.cpp 需要为每个 ABI 单独编译
- Release 模式开启代码缩减
- 分离模型文件 APK 扩展 (Android App Bundle)

---

## 十二、可扩展功能（后续版本）

- [ ] 多 QQ 号管理
- [ ] 关键词触发 + 正则匹配
- [ ] 图片识别 (接入多模态模型)
- [ ] 语音消息转文字
- [ ] RAG (检索增强，接入本地知识库)
- [ ] 工具调用 (Function Calling)
- [ ] 定时任务 / 群管功能
- [ ] 插件系统
- [ ] Web 管理面板 (远程配置)
- [ ] 群消息统计面板
