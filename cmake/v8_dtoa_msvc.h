// Force-included into v8_dtoa, which is a third-party library that declares its
// own FP_* constants and fpclassify() for Visual C++. Current versions define
// both in <math.h>, so give v8_dtoa's ones names of their own.

#ifndef LIBJ_CMAKE_V8_DTOA_MSVC_H_
#define LIBJ_CMAKE_V8_DTOA_MSVC_H_

#include <math.h>
#include <cmath>

#undef FP_NAN
#undef FP_INFINITE
#undef FP_ZERO
#undef FP_SUBNORMAL
#undef FP_NORMAL
#define fpclassify v8_dtoa_fpclassify

#endif  // LIBJ_CMAKE_V8_DTOA_MSVC_H_
