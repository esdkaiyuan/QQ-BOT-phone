#include <jni.h>
#include <android/log.h>
#include <mutex>
#include <string>
#include <vector>

#include "llama.h"

#define LOG_TAG "QQBotLlama"
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)

namespace {
std::mutex g_mutex;
bool g_backend_initialized = false;
std::string g_model_path;
llama_model * g_model = nullptr;
llama_context * g_ctx = nullptr;

void ensure_backend() {
    if (!g_backend_initialized) {
        llama_backend_init();
        g_backend_initialized = true;
    }
}

void release_locked() {
    if (g_ctx != nullptr) {
        llama_free(g_ctx);
        g_ctx = nullptr;
    }
    if (g_model != nullptr) {
        llama_model_free(g_model);
        g_model = nullptr;
    }
    g_model_path.clear();
}

jstring jni_string(JNIEnv * env, const std::string & value) {
    return env->NewStringUTF(value.c_str());
}

std::string jstring_to_string(JNIEnv * env, jstring value) {
    if (value == nullptr) return "";
    const char * chars = env->GetStringUTFChars(value, nullptr);
    std::string result(chars == nullptr ? "" : chars);
    if (chars != nullptr) env->ReleaseStringUTFChars(value, chars);
    return result;
}

void throw_state(JNIEnv * env, const char * message) {
    jclass cls = env->FindClass("java/lang/IllegalStateException");
    if (cls != nullptr) env->ThrowNew(cls, message);
}

bool ensure_model_locked(
        JNIEnv * env,
        const std::string & model_path,
        int n_ctx,
        int n_threads) {
    ensure_backend();
    if (g_model != nullptr && g_ctx != nullptr && g_model_path == model_path) {
        llama_set_n_threads(g_ctx, n_threads, n_threads);
        return true;
    }

    release_locked();

    llama_model_params model_params = llama_model_default_params();
    model_params.n_gpu_layers = 0;
    model_params.use_mmap = true;

    LOGI("Loading GGUF model: %s", model_path.c_str());
    g_model = llama_model_load_from_file(model_path.c_str(), model_params);
    if (g_model == nullptr) {
        throw_state(env, "本地模型加载失败，请确认 GGUF 文件完整且手机内存足够");
        return false;
    }

    llama_context_params ctx_params = llama_context_default_params();
    ctx_params.n_ctx = n_ctx;
    ctx_params.n_batch = 512;
    ctx_params.n_ubatch = 256;
    ctx_params.n_threads = n_threads;
    ctx_params.n_threads_batch = n_threads;

    g_ctx = llama_init_from_model(g_model, ctx_params);
    if (g_ctx == nullptr) {
        release_locked();
        throw_state(env, "本地模型上下文创建失败，请尝试更小的模型或降低上下文长度");
        return false;
    }

    g_model_path = model_path;
    return true;
}

std::vector<llama_token> tokenize_prompt(
        const llama_vocab * vocab,
        const std::string & prompt) {
    int32_t n_tokens = llama_tokenize(
        vocab,
        prompt.c_str(),
        static_cast<int32_t>(prompt.size()),
        nullptr,
        0,
        true,
        true);
    if (n_tokens < 0) n_tokens = -n_tokens;

    std::vector<llama_token> tokens(static_cast<size_t>(n_tokens));
    const int32_t written = llama_tokenize(
        vocab,
        prompt.c_str(),
        static_cast<int32_t>(prompt.size()),
        tokens.data(),
        n_tokens,
        true,
        true);
    if (written < 0) {
        tokens.clear();
    } else {
        tokens.resize(static_cast<size_t>(written));
    }
    return tokens;
}

std::string token_to_piece(const llama_vocab * vocab, llama_token token) {
    char buf[256];
    const int32_t n = llama_token_to_piece(vocab, token, buf, sizeof(buf), 0, true);
    if (n >= 0) {
        return std::string(buf, static_cast<size_t>(n));
    }

    std::vector<char> large(static_cast<size_t>(-n));
    const int32_t n_large = llama_token_to_piece(
        vocab,
        token,
        large.data(),
        static_cast<int32_t>(large.size()),
        0,
        true);
    if (n_large <= 0) return "";
    return std::string(large.data(), static_cast<size_t>(n_large));
}
}

extern "C" JNIEXPORT jboolean JNICALL
Java_com_example_qqbot_1flutter_llama_LlamaNative_isRuntimeAvailable(
        JNIEnv *,
        jobject) {
    return JNI_TRUE;
}

extern "C" JNIEXPORT jstring JNICALL
Java_com_example_qqbot_1flutter_llama_LlamaNative_generate(
        JNIEnv * env,
        jobject,
        jstring model_path_j,
        jstring prompt_j,
        jfloat temperature,
        jint max_tokens,
        jint n_ctx,
        jint n_threads) {
    std::lock_guard<std::mutex> lock(g_mutex);

    const std::string model_path = jstring_to_string(env, model_path_j);
    const std::string prompt = jstring_to_string(env, prompt_j);
    const int safe_ctx = n_ctx <= 0 ? 2048 : n_ctx;
    const int safe_threads = n_threads <= 0 ? 4 : n_threads;
    const int safe_max_tokens = max_tokens <= 0 ? 128 : max_tokens;

    if (model_path.empty()) {
        throw_state(env, "模型路径不能为空");
        return nullptr;
    }
    if (prompt.empty()) {
        throw_state(env, "Prompt 不能为空");
        return nullptr;
    }
    if (!ensure_model_locked(env, model_path, safe_ctx, safe_threads)) {
        return nullptr;
    }

    const llama_vocab * vocab = llama_model_get_vocab(g_model);
    llama_memory_clear(llama_get_memory(g_ctx), true);
    std::vector<llama_token> tokens = tokenize_prompt(vocab, prompt);
    if (tokens.empty()) {
        throw_state(env, "Prompt 分词失败");
        return nullptr;
    }
    if (tokens.size() + static_cast<size_t>(safe_max_tokens) >= llama_n_ctx(g_ctx)) {
        throw_state(env, "Prompt 超出本地模型上下文长度，请缩短聊天记录或降低最大回复长度");
        return nullptr;
    }

    llama_batch batch = llama_batch_get_one(tokens.data(), static_cast<int32_t>(tokens.size()));
    if (llama_decode(g_ctx, batch) != 0) {
        throw_state(env, "Prompt 解码失败");
        return nullptr;
    }

    llama_sampler * sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
    llama_sampler_chain_add(sampler, llama_sampler_init_top_k(40));
    llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.95f, 1));
    llama_sampler_chain_add(sampler, llama_sampler_init_temp(temperature <= 0.0f ? 0.7f : temperature));
    llama_sampler_chain_add(sampler, llama_sampler_init_dist(LLAMA_DEFAULT_SEED));

    std::string output;
    output.reserve(static_cast<size_t>(safe_max_tokens) * 8);

    for (int i = 0; i < safe_max_tokens; ++i) {
        llama_token token = llama_sampler_sample(sampler, g_ctx, -1);
        if (llama_vocab_is_eog(vocab, token)) {
            break;
        }

        llama_sampler_accept(sampler, token);
        output += token_to_piece(vocab, token);

        llama_token next = token;
        llama_batch next_batch = llama_batch_get_one(&next, 1);
        if (llama_decode(g_ctx, next_batch) != 0) {
            llama_sampler_free(sampler);
            throw_state(env, "生成过程中解码失败");
            return nullptr;
        }
    }

    llama_sampler_free(sampler);
    return jni_string(env, output);
}

extern "C" JNIEXPORT void JNICALL
Java_com_example_qqbot_1flutter_llama_LlamaNative_dispose(
        JNIEnv *,
        jobject) {
    std::lock_guard<std::mutex> lock(g_mutex);
    release_locked();
}
