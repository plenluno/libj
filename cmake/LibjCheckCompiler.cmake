# Stops configuration when the compiler cannot build libj as C++17.
function(libj_check_compiler id version)
    if((id STREQUAL "GNU" AND version VERSION_LESS 7) OR
       (id STREQUAL "Clang" AND version VERSION_LESS 5) OR
       (id STREQUAL "AppleClang" AND version VERSION_LESS 10) OR
       (id STREQUAL "MSVC" AND version VERSION_LESS 19.14))
        message(FATAL_ERROR
            "libj requires C++17: GCC 7, Clang 5, Apple Clang 10, "
            "or Visual Studio 2017 15.7 or later (found ${id} ${version}).")
    endif()
endfunction()
