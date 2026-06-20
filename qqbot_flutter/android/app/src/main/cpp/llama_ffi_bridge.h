// FFI Bridge C code
// This file provides the C interface that Dart FFI calls into.
// It wraps llama.cpp functions with a stable ABI.

#include <stddef.h>
#include <stdint.h>
#include "llama.h"

// Opaque model handle
typedef void* llama_model_handle;

// Opaque context handle
typedef void* llama_context_handle;

// Model parameters
typedef struct {
    const char* model_path;
    int n_ctx;        // context size (default 2048)
    int n_threads;    // number of threads (default 4)
    int n_gpu_layers; // GPU layers to offload (default 0 for mobile)
} llama_load_params;

// Sampling parameters
typedef struct {
    float temperature;
    int   top_k;
    float top_p;
    float repeat_penalty;
    int   max_tokens;
} llama_sampling_params;

/**
 * Load a GGUF model from file path.
 * Returns a handle on success, NULL on failure.
 * Caller must call llama_free_model() when done.
 */
llama_model_handle llama_load_model(const llama_load_params* params);

/**
 * Create a context from a loaded model.
 * Returns a handle on success, NULL on failure.
 */
llama_context_handle llama_new_context(llama_model_handle model, int n_ctx);

/**
 * Free a model handle.
 */
void llama_free_model(llama_model_handle model);

/**
 * Free a context handle.
 */
void llama_free_context(llama_context_handle ctx);

/**
 * Tokenize text into tokens.
 * Returns number of tokens written.
 */
int llama_tokenize(llama_context_handle ctx, const char* text,
                   int* tokens, int n_tokens_max, bool add_bos);

/**
 * Generate tokens from a prompt.
 * Callback is called for each generated token.
 * Returns the number of tokens generated, or -1 on error.
 */
int llama_generate(llama_context_handle ctx,
                   const int* prompt_tokens, int n_prompt_tokens,
                   const llama_sampling_params* params,
                   void (*callback)(const char* token_text, void* user_data),
                   void* user_data);

/**
 * Get the vocabulary string for a token.
 */
const char* llama_token_to_str(llama_context_handle ctx, int token);

/**
 * Print model info (name, params count, etc.)
 */
void llama_print_model_info(llama_model_handle model);
