package com.example.qqbot_flutter.native

/**
 * JNI bridge to llama.cpp native library.
 * This class provides the interface between Dart FFI and the native C/C++ code.
 */
class LlamaNative private constructor() {

    companion object {
        init {
            System.loadLibrary("llama_ffi")
        }
    }

    /**
     * Load a GGUF model from file path.
     * @param modelPath Absolute path to .gguf file
     * @param nCtx Context window size (e.g., 2048)
     * @param nThreads Number of CPU threads
     * @return Native pointer to model handle, 0 on failure
     */
    external fun loadModel(modelPath: String, nCtx: Int = 2048, nThreads: Int = 4): Long

    /**
     * Create a context from a loaded model.
     * @param modelHandle Pointer returned by loadModel
     * @param nCtx Context window size
     * @return Native pointer to context, 0 on failure
     */
    external fun createContext(modelHandle: Long, nCtx: Int = 2048): Long

    /**
     * Free a model handle.
     */
    external fun freeModel(modelHandle: Long)

    /**
     * Free a context handle.
     */
    external fun freeContext(ctxHandle: Long)

    /**
     * Generate text from a prompt.
     * @param ctxHandle Context handle
     * @param prompt Input text
     * @param temperature Sampling temperature (0.0 - 2.0)
     * @param maxTokens Maximum tokens to generate
     * @return Number of tokens generated, -1 on error
     */
    external fun generate(
        ctxHandle: Long,
        prompt: String,
        temperature: Float = 0.7f,
        maxTokens: Int = 512,
    ): Int

    /**
     * Check if the native library is available.
     */
    fun isAvailable(): Boolean = try {
        // Try to load the library
        System.loadLibrary("llama")
        true
    } catch (e: UnsatisfiedLinkError) {
        false
    }

    /**
     * Get native library info.
     */
    fun getLibraryInfo(): String {
        return "llama.cpp Android FFI bridge\n" +
               "ABI: ${android.os.Build.SUPPORTED_ABIS.joinToString(", ")}\n" +
               "Available: ${isAvailable()}"
    }
}
