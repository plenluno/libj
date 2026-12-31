#!/bin/sh
mkdir -p build.ios &&
cd build.ios &&
cmake -G Xcode -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_BUILD_TYPE=Release -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY "$@" .. &&
cmake --build . --config Release
