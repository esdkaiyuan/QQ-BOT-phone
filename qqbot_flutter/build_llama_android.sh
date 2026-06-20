#!/bin/bash
# build_llama_android.sh
# Builds llama.cpp for Android (arm64-v8a)
# Prerequisites: Android NDK r21+, CMake 3.22+

set -e

NDK_VERSION="r26b"
NDK_ROOT="${ANDROID_HOME:-$HOME/Android/Sdk}/ndk/$NDK_VERSION"
BUILD_DIR="$(dirname "$0")/build/android"
INSTALL_DIR="$(dirname "$0")/../android/app/src/main/jniLibs"

API_LEVEL=21
TARGET="aarch64-linux-android"
HOST="aarch64-linux-android"

echo "=== Building llama.cpp for Android arm64-v8a ==="
echo "NDK: $NDK_ROOT"
echo "Output: $INSTALL_DIR/arm64-v8a/"

mkdir -p "$BUILD_DIR/arm64-v8a"
cd "$BUILD_DIR/arm64-v8a"

cmake \
  -DCMAKE_TOOLCHAIN_FILE="$NDK_ROOT/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="arm64-v8a" \
  -DANDROID_PLATFORM="android-$API_LEVEL" \
  -DANDROID_STL="c++_static" \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_VULKAN=OFF \
  -DGGML_OPENMP=OFF \
  -DLLAMA_BUILD_SERVER=OFF \
  -DLLAMA_BUILD_TESTS=OFF \
  -DLLAMA_BUILD_EXAMPLES=OFF \
  ../../../../../llama.cpp

make -j$(nproc) llama

mkdir -p "$INSTALL_DIR/arm64-v8a"
cp libllama.so "$INSTALL_DIR/arm64-v8a/"
cp libllama_ffi.so "$INSTALL_DIR/arm64-v8a/" 2>/dev/null || true

echo "=== Build complete ==="
echo "Output: $INSTALL_DIR/arm64-v8a/libllama.so"
