#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

// A C++ type that QML code creates as `Counter`.
class Counter : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int value READ value WRITE setValue NOTIFY valueChanged)

public:
    using QObject::QObject;

    int value() const;
    void setValue(int value);

signals:
    void valueChanged();

private:
    int value_ = 0;
};
