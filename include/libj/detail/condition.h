// Copyright (c) 2013 Plenluno All rights reserved.

#ifndef LIBJ_DETAIL_CONDITION_H_
#define LIBJ_DETAIL_CONDITION_H_

#include <libj/detail/scoped_lock.h>

#include <condition_variable>

namespace libj {
namespace detail {

class Condition : private NonCopyable {
 public:
    void notify() {
        cond_.notify_one();
    }

    void notifyAll() {
        cond_.notify_all();
    }

    void wait(ScopedLock& lock) {
        cond_.wait(lock.lock_);
    }

 private:
    std::condition_variable cond_;
};

}  // namespace detail
}  // namespace libj

#endif  // LIBJ_DETAIL_CONDITION_H_
