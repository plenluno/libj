libj
====

[![CI](https://github.com/plenluno/libj/actions/workflows/ci.yml/badge.svg?branch=master)](https://github.com/plenluno/libj/actions/workflows/ci.yml)

libj is a cross-platform native runtime library equipped with Java/JavaScript-like API
and enables you to write efficient C++ code in a similar way to Java/JavaScript.

### Source Code

You need to clone all the dependant submodules to build libj.

    git clone --recursive https://github.com/plenluno/libj.git

### Build

libj is written in C++17. It needs one of these compilers and CMake 3.14 or
later:

* GCC 7
* Clang 5
* Apple Clang 10
* Visual Studio 2017 15.7

##### Linux/Mac

    mkdir libj/build
    cd libj/build
    cmake ..
    make

With Clang, libj is built against libc++ (`libc++` and `libc++abi`).

The memory management of libj is automatic, based on either shared_ptr or bdw-gc.  
libj uses shared_ptr by default. In order to use bdw-gc,  

    cmake -DLIBJ_USE_BDWGC=ON ..

The following option allows you to use thread-related classes and concurrent collection classes.

    cmake -DLIBJ_USE_THREAD=ON ..

##### Windows

Needs Visual Studio 2017 15.7 or later. The script builds x64 with the newest
installed Visual Studio. Pass `-A Win32` for a 32-bit library.

    tools/windows-cmake.ps1 [cmake-option ...]

##### Android

Needs a current LTS release of the Android NDK. The script builds
`armeabi-v7a` at the lowest API level the NDK supports.

    export ANDROID_NDK=/path/to/android-ndk
    tools/android-cmake.sh [cmake-option ...]

##### iOS

Needs Xcode. The script builds an `arm64` device library.

    tools/ios-cmake.sh [cmake-option ...]

### Use libj in a Program

* Compile your program as C++17 or later. `gnu++17` is allowed.
* A CMake target that links `j` is compiled as C++17 or later.
* With Clang on Linux, add `-stdlib=libc++` and link `c++` and `c++abi` in your
  own project.
* The `LIBJ_USE_CXX11` option and macro were removed. An old setting of the
  option is ignored.
* `JsClosure` is always built.

### Tests

    cmake -DLIBJ_BUILD_TEST=ON ..
    make
    gtest/libj-test

The test sources are compiled as `c++17`, or as `gnu++17` with
`-DLIBJ_TEST_GNU=ON`.
