# QQ Bot Usable MVP Design

Date: 2026-06-19

## Goal

Make the Flutter QQ bot app usable for the primary workflow: configure go-cqhttp and a cloud OpenAI-compatible model, receive OneBot messages, generate AI replies, and send them back to QQ.

## Scope

This MVP includes:

- A Flutter app that compiles and launches.
- Local configuration for bot QQ, go-cqhttp HTTP endpoint, OneBot WebSocket endpoint, and cloud AI settings.
- OneBot event ingestion over WebSocket.
- OneBot message sending over HTTP API.
- Reply routing for group messages that mention the bot and private messages.
- Cloud AI responses through an OpenAI-compatible chat completions endpoint.
- In-memory chat history for contextual replies and the log screen.
- Clear UI treatment for local GGUF inference as unavailable in this MVP.

This MVP excludes:

- Fully working local GGUF inference.
- Android/iOS long-running background reliability guarantees.
- Account/login management for go-cqhttp.
- Multi-bot management.

## Architecture

The app keeps the existing Riverpod-based structure, but tightens the boundaries between layers.

- UI screens read and update Riverpod providers.
- `ConfigStore` owns app configuration and persists it with a lightweight JSON file.
- `OneBotClient` owns the WebSocket event stream.
- `OneBotApi` owns HTTP calls to go-cqhttp.
- `MessageRouter` decides whether an event needs a reply and delegates generation to `AIOrchestrator`.
- `AIOrchestrator` delegates to `CloudAIProvider` for this MVP.
- `ChatHistoryStore` keeps recent messages in memory and exposes group/private context.
- `BotService` connects the pieces and manages start/stop lifecycle.

## Data Flow

1. User saves bot and AI settings in the UI.
2. User presses Start.
3. `BotService` validates config, creates the OneBot HTTP API client, connects WebSocket, and subscribes to events.
4. `OneBotClient` decodes JSON events into `OneBotEvent`.
5. `MessageRouter` filters events:
   - Group: only reply when the message mentions the configured bot QQ.
   - Private: reply to message events.
6. Router stores the user message, fetches recent context, calls `AIOrchestrator`, stores the assistant reply, and calls `OneBotApi` to send the reply.
7. UI stats and logs update through notifier state.

## Error Handling

- Missing bot config prevents start with a user-visible error.
- Missing AI config prevents AI initialization with a clear error.
- WebSocket failures update `BotService.lastError`.
- AI HTTP errors become readable exception messages and are surfaced in bot status.
- Message processing failures do not crash the service; they set `lastError` and keep the service alive.

## Testing And Verification

Because the local machine currently does not expose `flutter` on PATH, verification has two levels:

- Local static checks available in this environment: file-level consistency checks and PowerShell searches for unresolved stale references.
- Flutter checks to run when Flutter SDK is available: `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs` if Hive code generation remains used, `flutter analyze`, and at least one Android debug build.

Primary acceptance criteria:

- App entrypoint imports valid Dart files only.
- Provider graph constructs without missing constructor parameters.
- `OneBotClient`, `OneBotApi`, `MessageRouter`, `ChatHistoryStore`, and `BotService` method signatures line up.
- The local model UI does not claim usable inference in this MVP.
- The README describes the working cloud AI path accurately.
