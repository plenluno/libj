#!/bin/sh
# export ANDROID_NDK=/path/to/android-ndk
if [ -z "$ANDROID_NDK" ]; then
    echo "ANDROID_NDK is not set" >&2
    exit 1
fi
mkdir -p build.android &&
cd build.android &&
cmake -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI=armeabi-v7a "$@" .. &&
cmake --build .
