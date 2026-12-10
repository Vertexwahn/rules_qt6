#include "counter.h"

#include <QQmlComponent>
#include <QQmlEngine>
#include <QtQml/qqmlextensionplugin.h>
#include <QtTest/QtTest>

Q_IMPORT_QML_PLUGIN(DemoPlugin)

class TestQmlModule : public QObject
{
    Q_OBJECT

private slots:
    void createsTheCppType()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.loadFromModule("Demo", "Main");
        QVERIFY2(component.isReady(), qPrintable(component.errorString()));
        std::unique_ptr<QObject> object(component.create());
        auto* counter = qobject_cast<Counter*>(object.get());
        QVERIFY(counter != nullptr);
        QCOMPARE(counter->value(), 42);
    }
};

QTEST_GUILESS_MAIN(TestQmlModule)
#include "qml_module_test.moc"
