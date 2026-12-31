#!/bin/bash
# Checks how libj configures and builds on Linux: the behavior that the unit
# tests cannot observe. The compiler is taken from CC and CXX. OLD_CMAKE, when
# set, is a CMake older than libj accepts.
#
# usage: tools/tests/linux_config_test.sh
set -u

src=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export CC=${CC:-gcc} CXX=${CXX:-g++}
jobs=$(nproc)
failures=0

is_clang() {
    "$CXX" --version | grep -q clang
}

# the options a parent project or a program needs for libc++
stdlib_flags=
stdlib_libs=
if is_clang; then
    stdlib_flags=-stdlib=libc++
    stdlib_libs="c++ c++abi"
fi

includes="include deps/boost-svn deps/iv deps/jscre deps/rapidjson/include
    deps/convertutf"

check() {
    name=$1
    shift
    if ("$@") >"$work/check.log" 2>&1; then
        echo "ok   $name"
    else
        echo "FAIL $name"
        sed 's/^/     /' "$work/check.log" | tail -30
        failures=$((failures + 1))
    fi
}

# a source tree of its own, because configuration writes config.h into it
copy_source() {
    mkdir -p "$1"
    for entry in "$src"/*; do
        case ${entry##*/} in
            include|build*) ;;
            *) ln -s "$entry" "$1/" ;;
        esac
    done
    cp -r "$src/include" "$1/include"
    rm -f "$1/include/libj/config.h"
}

# configure <build-dir> <source-dir> [cmake-option ...]
configure() {
    build=$1
    source=$2
    shift 2
    cmake -S "$source" -B "$build" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON "$@" \
        >"$build.log" 2>&1 || { cat "$build.log"; return 1; }
}

# the compile commands of the files whose path matches, one per line
commands_of() {
    python3 - "$1/compile_commands.json" "$2" <<'EOF'
import json, os, re, sys
for entry in json.load(open(sys.argv[1])):
    path = os.path.realpath(entry['file'])
    if re.search(sys.argv[2], path):
        print(entry['command'])
EOF
}

library_sources='^(?!.*/gtest/gtest_).*\.(cpp|cc)$'
test_sources='/gtest/gtest_.*\.cpp$'

# every command of the matching files has a -std option that matches
all_use_standard() {
    commands=$(commands_of "$1" "$2")
    [ -n "$commands" ] || { echo "no compile command"; return 1; }
    ! echo "$commands" | grep -Ev -- "-std=($3)( |\$)"
}

tree=$work/tree
copy_source "$tree"
config=$tree/include/libj/config.h

# default options and the unit tests, built once for the checks below
configure "$work/main" "$tree" -DLIBJ_BUILD_TEST=ON
make -C "$work/main" -j"$jobs" >"$work/main.make.log" 2>&1
main_status=$?

# 40/SPEC-FR1-P1
builds_every_source_as_cxx17() {
    [ $main_status = 0 ] || { tail -30 "$work/main.make.log"; return 1; }
    all_use_standard "$work/main" "$library_sources" 'c\+\+17'
}
check "builds every source as C++17" builds_every_source_as_cxx17

# 40/SPEC-FR1-N1
uses_no_other_standard() {
    ! commands_of "$work/main" . | grep -E 'c\+\+0x|c\+\+11|c\+\+14|gnu\+\+'
}
check "uses no older or GNU standard" uses_no_other_standard

# 40/SPEC-FR9-P1
keeps_the_closure_and_its_tests() {
    nm -C "$work/main/libj.a" | grep -q 'libj::JsClosure::create' || return 1
    output=$("$work/main/gtest/libj-test" --gtest_filter='*Closure*') ||
        { echo "$output"; return 1; }
    echo "$output" | grep -E '\[  PASSED  \] [1-9]'
}
check "keeps JsClosure and its tests" keeps_the_closure_and_its_tests

# 40/SPEC-FR14-P1
compiles_the_tests_in_the_selected_dialect() {
    all_use_standard "$work/main" "$test_sources" 'c\+\+17' &&
        configure "$work/gnu" "$tree" -DLIBJ_BUILD_TEST=ON \
            -DLIBJ_TEST_GNU=ON &&
        all_use_standard "$work/gnu" "$test_sources" 'gnu\+\+17'
}
check "compiles the tests in the selected dialect" \
    compiles_the_tests_in_the_selected_dialect

# 40/SPEC-FR14-N2
keeps_the_library_iso_in_a_gnu_test_build() {
    all_use_standard "$work/gnu" "$library_sources" 'c\+\+17'
}
check "keeps the library ISO in a gnu++17 test build" \
    keeps_the_library_iso_in_a_gnu_test_build

# 40/SPEC-FR5-P1, 40/SPEC-FR11-P1, 40/SPEC-FR10-P1
configures_without_the_removed_option() {
    configure "$work/fresh" "$tree" &&
        ! grep LIBJ_USE_CXX11 "$work/fresh.log" &&
        ! grep -E 'CMake Error|libj requires' "$work/fresh.log"
}
check "configures without the removed option" \
    configures_without_the_removed_option

# 40/SPEC-FR5-N1
offers_no_switch_for_cxx11_or_the_closure() {
    cmake -LA -N "$work/fresh" | grep LIBJ_USE_THREAD >/dev/null &&
        ! cmake -LA -N "$work/fresh" |
        grep -E 'LIBJ_USE_CXX11|LIBJ_USE_CLOSURE'
}
check "offers no switch for C++11 or JsClosure" \
    offers_no_switch_for_cxx11_or_the_closure

# 40/SPEC-FR6-P1
defines_the_macros_of_the_chosen_options() {
    configure "$work/macros" "$tree" -DLIBJ_DEBUG=ON -DLIBJ_USE_EXCEPTION=ON \
        -DLIBJ_USE_ICONV=ON -DLIBJ_USE_THREAD=ON -DLIBJ_USE_UTF32=ON &&
        defined=$(grep '^#define LIBJ_' "$config" | awk '{print $2}' |
            grep -v -E '_H_$|^LIBJ_PF_|^LIBJ_USE_(MSVC|CLANG|GCC|UTF16)$' |
            sort | tr '\n' ' ') &&
        echo "$defined" &&
        [ "$defined" = "LIBJ_DEBUG LIBJ_USE_EXCEPTION LIBJ_USE_ICONV\
 LIBJ_USE_SP LIBJ_USE_THREAD LIBJ_USE_UTF32 " ]
}
check "defines the macros of the chosen options" \
    defines_the_macros_of_the_chosen_options

# 40/SPEC-FR6-N1, 40/SPEC-FR6-N2
never_defines_the_removed_macros() {
    configure "$work/removed" "$tree" -DLIBJ_USE_CXX11=ON \
        -DLIBJ_USE_CLOSURE=ON &&
        printf '%s\n' '#include <libj/config.h>' \
            '#if defined(LIBJ_USE_CXX11) || defined(LIBJ_USE_CLOSURE)' \
            '#error defined' '#endif' |
        "$CXX" -std=c++17 -I "$tree/include" -fsyntax-only -x c++ -
}
check "never defines the removed macros" never_defines_the_removed_macros

# 40/SPEC-FR6-N3
replaces_a_stale_config_header() {
    echo '#define LIBJ_USE_CXX11' >"$config" &&
        configure "$work/fresh" "$tree" &&
        ! grep LIBJ_USE_CXX11 "$config"
}
check "replaces a stale config header" replaces_a_stale_config_header

flags_of() {
    commands_of "$1" . | sed "s|$1|BUILD|g; s| -o [^ ]*| |"
}

# 40/SPEC-FR8-P1, 40/SPEC-FR8-N1
ignores_the_old_option_on_the_command_line() {
    for value in ON OFF anything; do
        configure "$work/old-$value" "$tree" -DLIBJ_BUILD_TEST=ON \
            -DLIBJ_USE_CXX11=$value || return 1
        ! grep LIBJ_USE_CXX11 "$work/old-$value.log" |
            grep -v -E 'not used|^ *LIBJ_USE_CXX11$' || return 1
        diff <(flags_of "$work/main") <(flags_of "$work/old-$value") ||
            return 1
    done
}
check "ignores the old option on the command line" \
    ignores_the_old_option_on_the_command_line

# 40/SPEC-FR8-P2
ignores_the_old_option_in_the_cache() {
    configure "$work/cached" "$tree" -DLIBJ_BUILD_TEST=ON &&
        echo 'LIBJ_USE_CXX11:BOOL=OFF' >>"$work/cached/CMakeCache.txt" &&
        configure "$work/cached" "$tree" &&
        diff <(flags_of "$work/main") <(flags_of "$work/cached")
}
check "ignores the old option in the cache" ignores_the_old_option_in_the_cache

# 40/SPEC-FR8-N2
does_not_bring_back_the_old_mode() {
    make -C "$work/old-OFF" -j"$jobs" j &&
        all_use_standard "$work/old-OFF" "$library_sources" 'c\+\+17' &&
        nm -C "$work/old-OFF/libj.a" | grep -q 'libj::JsClosure::create'
}
check "does not bring back the old mode" does_not_bring_back_the_old_mode

# 40/SPEC-FR9-N1
keeps_the_closure_when_asked_to_drop_it() {
    configure "$work/noclosure" "$tree" -DLIBJ_USE_CLOSURE=OFF &&
        make -C "$work/noclosure" -j"$jobs" j &&
        nm -C "$work/noclosure/libj.a" | grep -q 'libj::JsClosure::create'
}
check "keeps JsClosure when asked to drop it" \
    keeps_the_closure_when_asked_to_drop_it

# 40/SPEC-NFR2-N1
still_rejects_unsupported_combinations() {
    for options in "-DLIBJ_TRACE=ON" \
        "-DLIBJ_TRACE=ON -DLIBJ_DEBUG=ON -DLIBJ_USE_THREAD=ON" \
        "-DLIBJ_USE_BDWGC=ON -DLIBJ_USE_THREAD=ON"; do
        rm -rf "$work/rejected"
        ! configure "$work/rejected" "$tree" $options || return 1
    done
}
check "still rejects unsupported combinations" \
    still_rejects_unsupported_combinations

# 40/SPEC-FR10-P1, 40/SPEC-FR10-N1
checks_the_compiler_version() {
    cat >"$work/version.cmake" <<EOF
include($src/cmake/LibjCheckCompiler.cmake)
libj_check_compiler("\${ID}" "\${VERSION}")
EOF
    for compiler in GNU:7.0 Clang:5.0 AppleClang:10.0 MSVC:19.14; do
        cmake -DID=${compiler%:*} -DVERSION=${compiler#*:} \
            -P "$work/version.cmake" || return 1
    done
    for compiler in GNU:6.5.0 Clang:4.0 AppleClang:9.1 MSVC:19.13; do
        output=$(cmake -DID=${compiler%:*} -DVERSION=${compiler#*:} \
            -P "$work/version.cmake" 2>&1) && return 1
        echo "$output" | tr -s ' \n' ' ' |
            grep 'GCC 7, Clang 5, Apple Clang 10, or Visual Studio 2017 15.7' ||
            return 1
    done
}
check "checks the compiler version" checks_the_compiler_version

# 40/SPEC-FR11-N1
rejects_an_old_cmake() {
    output=$("$OLD_CMAKE" -S "$tree" -B "$work/oldcmake" 2>&1) && return 1
    echo "$output"
    echo "$output" | grep '3\.14' && [ ! -e "$work/oldcmake/Makefile" ]
}
if [ -n "${OLD_CMAKE:-}" ]; then
    check "rejects an old CMake" rejects_an_old_cmake
else
    echo "skip rejects an old CMake: OLD_CMAKE is not set"
fi

# parent <dir> <cmake-lines> [program]: a project that includes libj
parent() {
    dir=$1
    mkdir -p "$dir"
    copy_source "$dir/libj"
    {
        echo 'cmake_minimum_required(VERSION 3.14)'
        echo 'project(parent C CXX)'
        echo "$2"
        echo 'set(SUBMODULE_LIBJ ON)'
        echo 'add_subdirectory(libj)'
        for include in $includes; do
            echo "include_directories(libj/$include)"
        done
        echo "add_compile_options($stdlib_flags -fno-rtti)"
        echo 'add_executable(app main.cpp)'
        echo "target_link_libraries(app j $stdlib_libs)"
        echo 'add_library(mylib STATIC mylib.cpp)'
        echo 'target_link_libraries(mylib PUBLIC j)'
        echo 'add_executable(indirect indirect.cpp)'
        echo "target_link_libraries(indirect mylib $stdlib_libs)"
        echo 'add_executable(unrelated unrelated.cpp)'
    } >"$dir/CMakeLists.txt"
    cat >"$dir/main.cpp" <<'EOF'
#include <libj/js_array.h>
#include <libj/js_closure.h>

int main() {
    libj::JsClosure::Ptr f = libj::JsClosure::create(
        [](libj::JsArray::Ptr args) { return libj::Value(1); });
    libj::Value v = (*f)(libj::JsArray::create());
    return libj::to<int>(v) == 1 ? 0 : 1;
}
EOF
    echo 'int mylib() { return 0; }' >"$dir/mylib.cpp"
    echo 'int mylib(); int main() { return mylib(); }' >"$dir/indirect.cpp"
    echo 'int main() { return 0; }' >"$dir/unrelated.cpp"
}

# a compiler whose default standard is older than C++17
cat >"$work/old-cxx" <<EOF
#!/bin/sh
exec $CXX -std=gnu++98 "\$@"
EOF
chmod +x "$work/old-cxx"

parent_sources='/parent[^/]*/(main|mylib|indirect)\.cpp$'
libj_sources='/(src|deps)/.*\.(cpp|cc)$'

# 40/SPEC-FR2-P1, 40/SPEC-FR2-N1, 40/SPEC-FR4-P1, 40/SPEC-FR4-P4,
# 40/SPEC-FR9-P2
builds_a_parent_with_an_old_default() {
    parent "$work/parent-old" ''
    configure "$work/parent-old/build" "$work/parent-old" \
        -DCMAKE_CXX_COMPILER="$work/old-cxx" &&
        make -C "$work/parent-old/build" -j"$jobs" &&
        "$work/parent-old/build/app" &&
        all_use_standard "$work/parent-old/build" "$libj_sources" \
            'c\+\+17' &&
        all_use_standard "$work/parent-old/build" "$parent_sources" \
            '(c|gnu)\+\+17'
}
check "builds libj and linked targets in a parent with an old default" \
    builds_a_parent_with_an_old_default

# 40/SPEC-FR4-N1
leaves_unlinked_targets_alone() {
    commands=$(commands_of "$work/parent-old/build" '/unrelated\.cpp$')
    echo "$commands"
    [ -n "$commands" ] && ! echo "$commands" | grep -E -- '-std=(c|gnu)\+\+17'
}
check "leaves targets that do not link j alone" leaves_unlinked_targets_alone

# parent_standard <name> <cmake-lines> <expected -std of the parent's targets>
parent_standard() {
    parent "$work/parent-$1" "$2"
    configure "$work/parent-$1/build" "$work/parent-$1" \
        -DCMAKE_CXX_COMPILER="$work/old-cxx" &&
        all_use_standard "$work/parent-$1/build" "$parent_sources" "$3" &&
        all_use_standard "$work/parent-$1/build" "$libj_sources" 'c\+\+17'
}

# 40/SPEC-FR4-P2, 40/SPEC-FR2-N2
check "raises a parent's C++11 to C++17" \
    parent_standard 11 'set(CMAKE_CXX_STANDARD 11)' '(c|gnu)\+\+17'
# 40/SPEC-FR4-P2, 40/SPEC-FR2-N2
check "raises a parent's C++14 to C++17" \
    parent_standard 14 'set(CMAKE_CXX_STANDARD 14)' '(c|gnu)\+\+17'
# 40/SPEC-FR4-P3, 40/SPEC-FR2-N2
check "keeps a parent's C++20" \
    parent_standard 20 'set(CMAKE_CXX_STANDARD 20)' 'gnu\+\+(20|2a)'
# 40/SPEC-FR4-P5
check "keeps a parent's GNU extensions" \
    parent_standard gnu 'set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_EXTENSIONS ON)' 'gnu\+\+17'

# 40/SPEC-FR8-P3
ignores_the_old_option_of_a_parent() {
    parent "$work/parent-option" 'set(LIBJ_USE_CXX11 OFF)'
    configure "$work/parent-option/build" "$work/parent-option" &&
        make -C "$work/parent-option/build" -j"$jobs" app &&
        "$work/parent-option/build/app" &&
        all_use_standard "$work/parent-option/build" "$libj_sources" \
            'c\+\+17'
}
check "ignores the old option of a parent" ignores_the_old_option_of_a_parent

# 40/SPEC-FR4-N2
passes_no_libcxx_to_a_parent() {
    stdlib_flags= stdlib_libs= parent "$work/parent-plain" ''
    configure "$work/parent-plain/build" "$work/parent-plain" &&
        ! commands_of "$work/parent-plain/build" '/main\.cpp$' |
        grep -- -stdlib &&
        ! grep -E -- '-stdlib|-lc\+\+|-lc\+\+abi' \
            "$work/parent-plain/build/CMakeFiles/app.dir/link.txt"
}
if is_clang; then
    check "passes no libc++ settings to a parent" passes_no_libcxx_to_a_parent
fi

# 40/SPEC-FR3-P1, 40/SPEC-FR3-P2
links_a_program_with_every_public_header() {
    configure "$work/headers" "$tree" -DLIBJ_USE_THREAD=ON \
        -DLIBJ_USE_XML=ON &&
        make -C "$work/headers" -j"$jobs" || return 1
    {
        (cd "$tree/include" && ls libj/*.h libj/glue/*.h libj/xml/*.h |
            grep -v 'libj/trace\.h' | sed 's/.*/#include <&>/')
        echo 'int main() { libj::String::create("a"); return 0; }'
    } >"$work/headers.cpp"
    flags=
    for include in $includes deps/pugixml/src; do
        flags="$flags -I $tree/$include"
    done
    libs=$(find "$work/headers" -name '*.a')
    for standard in c++17 gnu++17; do
        "$CXX" -std=$standard $stdlib_flags -fno-rtti -fshort-wchar $flags \
            "$work/headers.cpp" -Wl,--start-group $libs -Wl,--end-group \
            -lpthread ${stdlib_libs:+-lc++abi} -o "$work/headers.out" &&
            "$work/headers.out" || return 1
    done
}
check "links a program with every public header" \
    links_a_program_with_every_public_header

# 40/SPEC-FR3-P1: a program may include any public header first
compiles_each_public_header_on_its_own() {
    flags=
    for include in $includes deps/pugixml/src; do
        flags="$flags -I $tree/$include"
    done
    configure "$work/alone" "$tree" -DLIBJ_USE_THREAD=ON \
        -DLIBJ_USE_XML=ON || return 1
    status=0
    for header in $(cd "$tree/include" &&
        ls libj/*.h libj/glue/*.h libj/xml/*.h | grep -v 'libj/trace\.h'); do
        echo "#include <$header>" |
            "$CXX" -std=c++17 $stdlib_flags -fno-rtti -fshort-wchar $flags \
                -fsyntax-only -x c++ - ||
            { echo "does not compile alone: $header"; status=1; }
    done
    return $status
}
check "compiles each public header on its own" \
    compiles_each_public_header_on_its_own

# 40/SPEC-FR7-P1, 40/SPEC-FR7-P2
keeps_the_pointer_and_thread_types() {
    if is_clang; then
        pointer=boost
    else
        pointer=std
    fi
    cat >"$work/types.cpp" <<EOF
#include <libj/string.h>
#include <libj/detail/mutex.h>
#include <type_traits>

static_assert(std::is_same<
    libj::String::CPtr, $pointer::shared_ptr<const libj::String> >::value,
    "unexpected pointer type");

int main() {
    libj::detail::Mutex mutex;
    return mutex.lock() && mutex.unlock() ? 0 : 1;
}
EOF
    flags=
    for include in $includes; do
        flags="$flags -I $tree/$include"
    done
    configure "$work/types" "$tree" &&
        "$CXX" -std=c++17 $stdlib_flags -fsyntax-only $flags "$work/types.cpp" &&
        grep -q 'std::mutex mutex_' "$tree/include/libj/detail/mutex.h"
}
check "keeps the pointer and thread types" keeps_the_pointer_and_thread_types

# 40/SPEC-FR7-N1
has_no_condition_on_the_removed_macro() {
    ! grep -rn LIBJ_USE_CXX11 "$src/CMakeLists.txt" "$src/cmake" \
        "$src/include" "$src/src" "$src/gtest" "$src/tools"/*.sh \
        "$src/tools"/*.ps1 --exclude=config.h --exclude='*_test.*'
}
check "has no condition on the removed macro" \
    has_no_condition_on_the_removed_macro

# 40/SPEC-FR12-N1
selects_no_old_toolchain() {
    ! grep -E 'Visual Studio 11|4\.9' --exclude='*_test.*' \
        "$src/tools"/*.sh "$src/tools"/*.ps1
}
check "selects no old toolchain in the scripts" selects_no_old_toolchain

# 40/SPEC-NFR4-P1, 40/SPEC-NFR4-N1
fails_the_compile_error_cases_for_their_own_reason() {
    configure "$work/btest" "$tree" || return 1
    cases=$(sed -n 's/^ *- g++ //p' "$src/btest/btest.yaml")
    [ "$(echo "$cases" | wc -l)" = 12 ] || return 1
    echo "$cases" | while read -r arguments; do
        case $arguments in
            *immutable1.cpp) reason="Ptr" ;;
            *immutable2.cpp|*mutable1.cpp) reason="conver" ;;
            *immutable[34].cpp|*mutable[23].cpp) reason="deleted" ;;
            *value[23].cpp) reason="invalid conversion|matching function" ;;
            *) reason="discards qualifiers|viable overloaded|no match for" ;;
        esac
        case $arguments in
            -std=c++17\ *) ;;
            *) exit 1 ;;
        esac
        output=$(cd "$tree" && "$CXX" $stdlib_flags $arguments 2>&1) && exit 1
        echo "$output"
        ! echo "$output" | grep -E 'fatal error|No such file' || exit 1
        echo "$output" | grep -E "error.*($reason)" || exit 1
    done
}
check "fails the compile-error cases for their own reason" \
    fails_the_compile_error_cases_for_their_own_reason

# 40/SPEC-NFR5-P1, 40/SPEC-FR3-N1
documents_the_requirements() {
    readme=$(tr -s ' \r\n' ' ' <"$src/README.md")
    for text in 'written in C++17' 'GCC 7' 'Clang 5' 'Apple Clang 10' \
        'Visual Studio 2017 15.7' 'CMake 3.14' 'Android NDK' 'Needs Xcode' \
        'Compile your program as C++17 or later' '`gnu++17` is allowed' \
        'links `j` is compiled as C++17 or later' \
        'add `-stdlib=libc++` and link `c++` and `c++abi`' \
        '`LIBJ_USE_CXX11` option and macro were removed' \
        '`JsClosure` is always built'; do
        case $readme in
            *"$text"*) ;;
            *) echo "missing: $text"; return 1 ;;
        esac
    done
}
check "documents the requirements" documents_the_requirements

[ $failures = 0 ] || { echo "$failures check(s) failed"; exit 1; }
