// llama_ffi_bridge.c
// C implementation of the FFI bridge
// Compile with: gcc -shared -fPIC -o libllama_ffi.so llama_ffi_bridge.c -lllama

#include "llama_ffi_bridge.h"
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

// Forward declarations from llama.cpp
extern struct llama_model* llama_load_model_from_file(const char * path_model, struct llama_model_params params);
extern struct llama_context* llama_new_context_with_model(const struct llama_model * model, struct llama_context_params params);
extern void llama_free_model(struct llama_model * model);
extern void llama_free_context(struct llama_context * ctx);
extern int llama_tokenize(const struct llama_context * ctx, const char * text, llama_token * tokens, int n_tokens_max, bool add_bos);
extern int llama_decode(struct llama_context * ctx, const llama_token * tokens, int n_tokens, int n_past);
extern int llama_sample_token(struct llama_context * ctx, struct llama_sampling_context * ctx_sampling);
extern const char* llama_token_to_str(const struct llama_context * ctx, llama_token token);

llama_model_handle llama_load_model(const llama_load_params* params) {
    struct llama_model_params model_params = llama_model_default_params();
    // Configure model params for mobile (CPU only, limited threads)
    model_params.n_gpu_layers = params->n_gpu_layers;

    return (llama_model_handle)llama_load_model_from_file(params->model_path, model_params);
}

llama_context_handle llama_new_context(llama_model_handle model, int n_ctx) {
    struct llama_context_params ctx_params = llama_context_default_params();
    ctx_params.n_ctx = n_ctx;
    ctx_params.n_threads = 4;
    ctx_params.n_batch = 512;

    return (llama_context_handle)llama_new_context_with_model(
        (const struct llama_model*)model, ctx_params);
}

void llama_free_model(llama_model_handle model) {
    llama_free_model((struct llama_model*)model);
}

void llama_free_context(llama_context_handle ctx) {
    llama_free_context((struct llama_context*)ctx);
}

int llama_tokenize(llama_context_handle ctx, const char* text,
                   int* tokens, int n_tokens_max, bool add_bos) {
    return llama_tokenize(
        (const struct llama_context*)ctx,
        text, tokens, n_tokens_max, add_bos);
}

int llama_generate(llama_context_handle ctx,
                   const int* prompt_tokens, int n_prompt_tokens,
                   const llama_sampling_params* params,
                   void (*callback)(const char* token_text, void* user_data),
                   void* user_data) {

    struct llama_context* lctx = (struct llama_context*)ctx;

    // Decode prompt
    int ret = llama_decode(lctx, prompt_tokens, n_prompt_tokens, 0);
    if (ret != 0) {
        fprintf(stderr, "Failed to decode prompt\n");
        return -1;
    }

    // Setup sampling context
    struct llama_sampling_context* smpl = llama_sampling_init(
        llama_model_n_vocab(llama_get_model(lctx)),
        params->temperature,
        params->top_k,
        params->top_p,
        params->repeat_penalty
    );

    // Generate tokens one by one
    int generated = 0;
    for (int i = 0; i < params->max_tokens; i++) {
        int token_id = llama_sample_token(smpl, lctx);

        // Check for EOS
        if (token_id == llama_token_eos(llama_get_model(lctx))) {
            break;
        }

        // Convert token to string
        const char* token_str = llama_token_to_str(lctx, token_id);
        if (token_str && callback) {
            callback(token_str, user_data);
        }

        generated++;

        // Feed token back for next iteration
        llama_decode(lctx, &token_id, 1, n_prompt_tokens + i);
    }

    llama_sampling_free(smpl);
    return generated;
}

const char* llama_token_to_str(llama_context_handle ctx, int token) {
    return llama_token_to_str((const struct llama_context*)ctx, (llama_token)token);
}

void llama_print_model_info(llama_model_handle model) {
    const struct llama_model* lmodel = (const struct llama_model*)model;
    printf("Model: %s\n", llama_model_name(lmodel));
    printf("Vocab size: %d\n", llama_model_n_vocab(lmodel));
    printf("Parameters: %d\n", llama_model_n_params(lmodel));
}
