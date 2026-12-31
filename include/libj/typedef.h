// Copyright (c) 2012-2013 Plenluno All rights reserved.

#ifndef LIBJ_TYPEDEF_H_
#define LIBJ_TYPEDEF_H_

#include <libj/config.h>

// libc++ has no std::auto_ptr in C++17, which the bundled Boost does not detect.
#if defined(__clang__) && !defined(BOOST_NO_AUTO_PTR)
# define BOOST_NO_AUTO_PTR
#endif

#include <stddef.h>
#include <stdint.h>
#include <boost/cstdint.hpp>
#include <string>

namespace libj {

typedef bool Boolean;
typedef int8_t Byte;
typedef int16_t  Short;
typedef int32_t Int;
typedef int64_t Long;
typedef uint8_t UByte;
typedef uint16_t UShort;
typedef uint32_t UInt;
typedef uint64_t ULong;
typedef float Float;
typedef double Double;
typedef char16_t Char16;
typedef char32_t Char32;
typedef size_t Size;
typedef uintptr_t TypeId;

#ifdef LIBJ_USE_UTF32
    typedef Char32 Char;
#else
    typedef Char16 Char;
#endif

}  // namespace libj

#endif  // LIBJ_TYPEDEF_H_
