// ndk-build/Android.mk
// Alternative NDK build configuration (for ndk-build instead of CMake)

LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := llama
LOCAL_SRC_FILES := \
    llama_ffi_bridge.c
LOCAL_C_INCLUDES := $(LOCAL_PATH)/../../../llama.cpp
LOCAL_CFLAGS := -O3 -DNDEBUG -ffunction-sections -fdata-sections -D_GNU_SOURCE
LOCAL_LDLIBS := -llog -lm -landroid
LOCAL_ARM_NEON := true
LOCAL_ARM_MODE := arm
include $(BUILD_SHared_LIBRARY)
