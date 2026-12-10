#include <QtTest/QtTest>

// A class with signals that only this file knows: moc's output for it is included below.
class Counter : public QObject
{
    Q_OBJECT

public:
    void increment()
    {
        emit changed(++value);
    }

signals:
    void changed(int value);

private:
    int value = 0;
};

class TestMocSource : public QObject
{
    Q_OBJECT

private slots:
    void signalsWork()
    {
        Counter counter;
        QSignalSpy spy(&counter, &Counter::changed);
        counter.increment();
        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy.takeFirst().at(0).toInt(), 1);
    }
};

QTEST_GUILESS_MAIN(TestMocSource)
#include "moc_source_test.moc"
