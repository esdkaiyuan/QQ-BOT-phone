# ProGuard rules for llama.cpp native library
-keep class org.ffmpeg.llama.** { *; }
-keep class com.example.qqbot_flutter.native.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep C struct fields used by FFI
-keepclassmembers class * {
    public *;
}

# Optimize native library loading
-dontwarn java.lang.ClassValue
-dontwarn org.conscrypt.**
