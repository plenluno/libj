#!/bin/bash
# Builds libj with every combination of its build options that configuration
# accepts, prints one "<result> <options>" line for each, and fails when an
# accepted combination does not build, or when configuration fails for any
# reason other than a combination rule of CMakeLists.txt.
#
# usage: test/configure/option_combinations.sh [libj-source-dir] [jobs]
src=$(cd "${1:-$(dirname "$0")/../..}" && pwd)
jobs=${2:-$(nproc)}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

build() {
    i=$1
    options=
    bit=0
    for name in DEBUG TRACE USE_BDWGC USE_EXCEPTION USE_ICONV USE_THREAD \
                USE_UTF32 USE_XML; do
        [ $((i >> bit & 1)) = 1 ] && options="$options -DLIBJ_$name=ON"
        bit=$((bit + 1))
    done

    # configuration writes config.h into the source tree, so each build
    # directory gets a tree of its own
    mkdir -p "$work/$i/src"
    for entry in "$src"/*; do
        [ "${entry##*/}" = include ] || ln -s "$entry" "$work/$i/src/"
    done
    cp -r "$src/include" "$work/$i/src/include"
    rm -f "$work/$i/src/include/libj/config.h"

    mkdir "$work/$i/build"
    cd "$work/$i/build" || exit 1
    # the combination rules of CMakeLists.txt, in the order it checks them
    rule=
    case "$options " in
        *TRACE=ON*)
            case "$options " in
                *DEBUG=ON*)
                    [[ $options == *USE_THREAD=ON* ]] &&
                        rule='LIBJ_TRACE=ON but LIBJ_USE_THREAD=ON' ;;
                *) rule='LIBJ_TRACE=ON but LIBJ_DEBUG=OFF' ;;
            esac ;;
    esac
    if [ -z "$rule" ] && [[ $options == *USE_BDWGC=ON* ]] &&
        [[ $options == *USE_THREAD=ON* ]]; then
        rule='LIBJ_USE_BDWGC=ON but LIBJ_USE_THREAD=ON'
    fi

    if ! cmake $options ../src >cmake.log 2>&1; then
        if [ -n "$rule" ] && grep -qF "$rule" cmake.log; then
            echo "rejected$options"
        else
            echo "failed$options"
        fi
    elif make j >make.log 2>&1; then
        echo "built$options"
    else
        echo "failed$options"
    fi
    rm -rf "$work/$i"
}

export src work
export -f build
# 40/SPEC-NFR2-P1
results=$(seq 0 255 | xargs -P "$jobs" -I{} bash -c 'build {}' | sort)
echo "$results"
echo "$results" | grep -q '^built' && ! echo "$results" | grep -q '^failed'
