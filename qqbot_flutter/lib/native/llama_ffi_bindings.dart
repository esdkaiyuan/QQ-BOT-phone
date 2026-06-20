class LlamaBindingsUnavailable {
  const LlamaBindingsUnavailable();

  Never unsupported() {
    throw UnsupportedError('本地 GGUF 推理尚未在此 MVP 中启用。');
  }
}
