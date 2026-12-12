#include "rep_switch_source.h"

#include <QtTest/QtTest>

// The class that repc generated from switch.rep, with the slot implemented.
class Switch : public SwitchSimpleSource
{
    Q_OBJECT

public:
    void toggle() override
    {
        setOn(!on());
    }
};

class TestRepc : public QObject
{
    Q_OBJECT

private slots:
    void sourceHasTheProperty()
    {
        Switch light;
        QSignalSpy spy(&light, &SwitchSource::onChanged);
        QVERIFY(!light.on());
        light.toggle();
        QVERIFY(light.on());
        QCOMPARE(spy.count(), 1);
    }
};

QTEST_GUILESS_MAIN(TestRepc)
#include "repc_test.moc"
