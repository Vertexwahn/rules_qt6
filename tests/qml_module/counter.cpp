#include "counter.h"

int Counter::value() const
{
    return value_;
}

void Counter::setValue(int value)
{
    if (value_ == value) {
        return;
    }
    value_ = value;
    emit valueChanged();
}
