# QQ Bot Usable MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Flutter QQ bot app compile and support the cloud AI plus OneBot reply workflow.

**Architecture:** Keep the existing Riverpod and layered Flutter structure, but repair mismatched boundaries. The MVP uses WebSocket for OneBot events, HTTP for OneBot replies, JSON file persistence for configuration, in-memory chat history, and cloud AI only.

**Tech Stack:** Flutter, Dart, Riverpod, HTTP, web_socket_channel, path_provider, file_picker.

---

## File Structure

- Modify `lib/main.dart`: initialize storage and use the main shell screen.
- Modify `lib/app/app.dart`: expose simple page state only.
- Delete or neutralize `lib/app.dart`: remove invalid Dart content from the Dart source tree.
- Modify `lib/data/models/bot_config.dart`: keep a plain Dart config model with JSON serialization.
- Modify `lib/data/storage/config_store.dart`: persist config through JSON file storage.
- Modify `lib/data/storage/chat_history_store.dart`: import `ChatMessage`, add contextual query methods, and expose a provider.
- Modify `lib/core/onebot/onebot_client.dart`: implement WebSocket connection and event decoding.
- Modify `lib/core/onebot/onebot_api.dart`: keep HTTP API sending only and remove duplicate client naming.
- Modify `lib/core/message/message_filter.dart`: make group/private reply rules explicit.
- Modify `lib/core/message/msg_router.dart`: align constructor, context lookup, AI call, and reply callback.
- Modify `lib/core/bot/bot_service_provider.dart`: wire dependencies correctly.
- Modify `lib/core/onebot/onebot_service.dart`: validate config, initialize AI, connect OneBot, send replies.
- Modify `lib/core/ai/cloud_ai_provider.dart`: make OpenAI-compatible streaming/non-streaming parsing robust.
- Modify UI screens as needed: ensure config fields map to working settings and local model mode is labeled unavailable.
- Modify `ios/Podfile`: replace invalid YAML with a standard Flutter Podfile.
- Modify `README.md`: document the working MVP path and local model limitation.

## Tasks

### Task 1: Repair entrypoint and invalid source files

- [ ] Replace invalid `lib/app.dart` content with a harmless export or remove imports that reference it.
- [ ] Initialize Flutter bindings and config storage in `lib/main.dart`.
- [ ] Use the existing `HomeScreen` as the first shell screen without unused router reads.
- [ ] Run a source scan for invalid YAML content inside `.dart` files.

### Task 2: Make config storage usable

- [ ] Convert bot config to plain JSON serialization if generated Hive adapters are missing.
- [ ] Implement `ConfigStore.init`, `update`, and `save` with path_provider and JSON file IO.
- [ ] Ensure default config contains sensible localhost endpoints.
- [ ] Ensure config UI writes every setting required by `BotService`.

### Task 3: Implement OneBot transport

- [ ] Implement `OneBotClient.connect`, `disconnect`, and `eventStream`.
- [ ] Decode JSON events into `OneBotEvent`.
- [ ] Implement `OneBotApi.sendGroupMessage` and `sendPrivateMessage` against go-cqhttp HTTP API.
- [ ] Keep connection errors visible through stream errors.

### Task 4: Repair message routing

- [ ] Add `ChatHistoryStore.getMessages`.
- [ ] Make `MessageFilter` reply to private messages and group messages mentioning the bot.
- [ ] Strip bot mentions from group prompts.
- [ ] Send replies to the correct group or user target.

### Task 5: Wire bot lifecycle

- [ ] Wire `botServiceProvider` with shared `ChatHistoryStore`, `AIOrchestrator`, `ConfigStore`, and runtime OneBot API.
- [ ] Validate bot QQ, HTTP endpoint, WebSocket endpoint, and cloud AI config before start.
- [ ] Initialize cloud AI before connecting.
- [ ] Keep counters and errors accurate.

### Task 6: Make cloud AI provider robust

- [ ] Support OpenAI-compatible `/chat/completions` URLs and base URLs.
- [ ] Parse non-streaming JSON choices.
- [ ] Parse streaming `data:` server-sent events when enabled by provider code.
- [ ] Return readable errors for HTTP failures.

### Task 7: Make UI honest and coherent

- [ ] Ensure Home, Config, AI Config, Model Manager, and Chat Log screens compile against fixed providers.
- [ ] Disable or clearly mark local model inference as unavailable in this MVP.
- [ ] Keep user actions visible through snackbars/status text.

### Task 8: Repair platform metadata and docs

- [ ] Replace invalid `ios/Podfile` with a standard Flutter Podfile.
- [ ] Update README quick start for cloud AI MVP.
- [ ] Mention local GGUF as planned, not working in this MVP.

### Task 9: Verify

- [ ] Run available local scans for unresolved obvious symbols and invalid file content.
- [ ] Attempt `flutter --version`; if unavailable, report that Flutter SDK is not on PATH.
- [ ] If Flutter is available, run `flutter pub get`.
- [ ] If Flutter is available, run `flutter analyze`.
- [ ] If Flutter is available, run a debug build command for the available platform.

## Self-Review

Spec coverage: The plan covers launch, config persistence, OneBot WebSocket ingestion, OneBot HTTP replies, cloud AI, chat history, UI honesty, docs, and verification.

Placeholder scan: The plan avoids unspecified implementation placeholders and names concrete files and behaviors.

Type consistency: The implementation will align `OneBotClient`, `OneBotApi`, `MessageRouter`, `ChatHistoryStore`, and `BotService` signatures during execution.
