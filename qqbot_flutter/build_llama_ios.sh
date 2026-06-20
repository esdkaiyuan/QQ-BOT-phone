#!/bin/bash
# build_llama_ios.sh
# Builds llama.cpp for iOS (arm64)
# Prerequisites: Xcode command line tools, cmake

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build/ios"
INSTALL_DIR="$SCRIPT_DIR/ios/Runner/Frameworks"

IOS_DEPLOYMENT_TARGET="13.0"

echo "=== Building llama.cpp for iOS arm64 ==="
echo "Output: $INSTALL_DIR/"

mkdir -p "$BUILD_DIR/ios-arm64"
cd "$BUILD_DIR/ios-arm64"

cmake \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="$IOS_DEPLOYMENT_TARGET" \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_VULKAN=OFF \
  -DGGML_OPENMP=OFF \
  -DLLAMA_BUILD_SERVER=OFF \
  -DLLAMA_BUILD_TESTS=OFF \
  -DLLAMA_BUILD_EXAMPLES=OFF \
  -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
  -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED=NO \
  ../../../../../llama.cpp

make -j$(sysctl -n hw.ncpu) llama

mkdir -p "$INSTALL_DIR"
cp libllama.a "$INSTALL_DIR/"

echo "=== Build complete ==="
echo "Output: $INSTALL_DIR/libllama.a"

# Also build for iOS Simulator (x86_64)
echo "=== Building for iOS Simulator (x86_64) ==="
mkdir -p "$BUILD_DIR/ios-simulator"
cd "$BUILD_DIR/ios-simulator"

cmake \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="$IOS_DEPLOYMENT_TARGET" \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_VULKAN=OFF \
  -DGGML_OPENMP=OFF \
  -DLLAMA_BUILD_SERVER=OFF \
  -DLLAMA_BUILD_TESTS=OFF \
  -DLLAMA_BUILD_EXAMPLES=OFF \
  -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
  -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED=NO \
  ../../../../../llama.cpp

make -j$(sysctl -n hw.ncpu) llama

mkdir -p "$INSTALL_DIR/ios-arm64_x86_64-simulator"
cp libllama.a "$INSTALL_DIR/ios-arm64_x86_64-simulator/"

echo "=== All iOS builds complete ==="
