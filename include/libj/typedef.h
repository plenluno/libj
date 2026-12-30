// Copyright (c) 2012-2013 Plenluno All rights reserved.

#ifndef LIBJ_TYPEDEF_H_
#define LIBJ_TYPEDEF_H_

#include <libj/config.h>

#include <stddef.h>
#include <stdint.h>
#include <boost/cstdint.hpp>
#include <string>

#ifndef LIBJ_USE_CXX11

typedef uint16_t char16_t;
typedef uint32_t char32_t;

namespace std {

typedef basic_string<char16_t> u16string;
typedef basic_string<char32_t> u32string;

}  // namespace std

#endif  // LIBJ_USE_CXX11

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
