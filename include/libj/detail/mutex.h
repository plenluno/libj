// Copyright (c) 2013 Plenluno All rights reserved.

#ifndef LIBJ_DETAIL_MUTEX_H_
#define LIBJ_DETAIL_MUTEX_H_

#include <libj/config.h>
#include <libj/detail/noncopyable.h>

# include <mutex>

namespace libj {
namespace detail {

class ScopedLock;

class Mutex : private NonCopyable {
 public:
    Boolean lock() {
        mutex_.lock();
        return true;
    }

    Boolean unlock() {
        mutex_.unlock();
        return true;
    }

 private:
    std::mutex mutex_;

    friend class ScopedLock;
};

}  // namespace detail
}  // namespace libj

#endif  // LIBJ_DETAIL_MUTEX_H_
