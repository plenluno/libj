// Copyright (c) 2013 Plenluno All rights reserved.

#ifndef LIBJ_DETAIL_THREAD_H_
#define LIBJ_DETAIL_THREAD_H_

#include <libj/thread.h>
#include <libj/exception.h>

# include <thread>

namespace libj {
namespace detail {

class FunctionHolder {
 public:
    FunctionHolder(Function::Ptr f) : func_(f) {}

    void operator()() {
        (*func_)();
    }

 private:
    Function::Ptr func_;
};

class Thread : public libj::Thread {
 public:
    Thread(Function::Ptr func)
        : thread_(NULL)
        , finish_(false)
        , func_(func) {}

    virtual ~Thread() {
        if (isAlive()) {
            thread_->detach();
        }
        delete thread_;
    }

    virtual void start() {
        if (thread_) {
            LIBJ_THROW(Error::ILLEGAL_STATE);
        } else {
            FunctionHolder holder(func_);
            thread_ = new std::thread(holder);
        }
    }

    virtual void join() {
        if (isAlive()) {
            thread_->join();
            finish_ = true;
        }
    }

    virtual String::CPtr toString() const {
        return String::create();
    }

 private:
    Boolean isAlive() const {
        return thread_ && !finish_;
    }

    std::thread* thread_;
    Boolean finish_;
    Function::Ptr func_;
};

}  // namespace detail
}  // namespace libj

#endif  // LIBJ_DETAIL_THREAD_H_
