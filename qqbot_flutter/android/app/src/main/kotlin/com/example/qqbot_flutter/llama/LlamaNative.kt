package com.example.qqbot_flutter.llama

object LlamaNative {
    init {
        System.loadLibrary("qqbot_llama_jni")
    }

    external fun isRuntimeAvailable(): Boolean

    external fun generate(
        modelPath: String,
        prompt: String,
        temperature: Float,
        maxTokens: Int,
        contextLength: Int,
        threads: Int
    ): String

    external fun dispose()
}
