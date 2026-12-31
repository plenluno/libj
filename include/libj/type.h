// Copyright (c) 2012 Plenluno All rights reserved.

#ifndef LIBJ_TYPE_H_
#define LIBJ_TYPE_H_

#include <libj/detail/type.h>

namespace libj {

template <typename T, detail::Category =
    std::is_base_of<detail::MutableBase, T>::value
        ? detail::MUTABLE
        : std::is_base_of<detail::ImmutableBase, T>::value
            ? detail::IMMUTABLE
            : std::is_base_of<detail::SingletonBase, T>::value
                ? detail::SINGLETON
                : std::is_base_of<detail::ObjectBase, T>::value
                    ? detail::OBJECT
                    : detail::PRIMITIVE>
class Type {
 public:
    typedef LIBJ_PTR_TYPE(T) Ptr;
    typedef LIBJ_CPTR_TYPE(T) CPtr;
    static TypeId id() { LIBJ_RETURN_TYPE_ID; }
};

template<typename T>
class Type<T, detail::IMMUTABLE> {
 public:
    typedef LIBJ_CPTR_TYPE(T) CPtr;
    static TypeId id() { LIBJ_RETURN_TYPE_ID; }
};

template<typename T>
class Type<T, detail::PRIMITIVE> {
 public:
    static TypeId id() { LIBJ_RETURN_TYPE_ID; }
};

}  // namespace libj

#endif  // LIBJ_TYPE_H_
