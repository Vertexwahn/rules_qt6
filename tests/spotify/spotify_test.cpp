#include "spotify/spotifyapi.h"
#include "spotify/spotifymodel.h"

#include <QQmlComponent>
#include <QQmlEngine>
#include <QtQml/qqmlextensionplugin.h>
#include <QtTest/QtTest>

Q_IMPORT_QML_PLUGIN(SpotifyPlugin)

class TestSpotify : public QObject
{
    Q_OBJECT

private slots:
    void createsTheCppTypes()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import Spotify\n"
                          "SpotifyModel { spotifyApi: SpotifyAPI { clientId: 'id' } }", QUrl());
        QVERIFY2(component.isReady(), qPrintable(component.errorString()));
        std::unique_ptr<QObject> object(component.create());
        auto* model = qobject_cast<SpotifyModel*>(object.get());
        QVERIFY(model != nullptr);
        QVERIFY(model->spotifyApi() != nullptr);
        QCOMPARE(model->spotifyApi()->clientId(), "id");
        QVERIFY(!model->spotifyApi()->isAuthenticated());
    }

    void readsTheArtists()
    {
        // One raw string per line, since moc does not support // (of the URLs) in multi-line raw strings
        const QByteArray json =
            R"({"items": [)"
            R"({"name": "A", "images": [{"url": "https://example.com/a.png"}], "href": "https://example.com/a"},)"
            R"({"name": "B", "images": []})"
            R"(]})";
        SpotifyModel model;
        QVERIFY(model.setArtists(json));
        QCOMPARE(model.rowCount(), 2);
        QCOMPARE(model.data(model.index(0), SpotifyModel::NameRole).toString(), "A");
        QCOMPARE(model.data(model.index(0), SpotifyModel::ImageURLRole).toString(), "https://example.com/a.png");
        QCOMPARE(model.data(model.index(1), SpotifyModel::NameRole).toString(), "B");
        QCOMPARE(model.data(model.index(1), SpotifyModel::ImageURLRole).toString(), "");
        QVERIFY(!model.setArtists("no JSON"));
    }
};

QTEST_GUILESS_MAIN(TestSpotify)
#include "spotify_test.moc"
