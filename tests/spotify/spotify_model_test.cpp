#include "spotify/spotifymodel.h"

#include <QSignalSpy>
#include <QtTest/QtTest>

class TestSpotifyModel : public QObject
{
    Q_OBJECT

private slots:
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
        QCOMPARE(model.data(model.index(0), SpotifyModel::HrefRole).toString(), "https://example.com/a");
        QCOMPARE(model.data(model.index(1), SpotifyModel::NameRole).toString(), "B");
        QCOMPARE(model.data(model.index(1), SpotifyModel::ImageURLRole).toString(), "");
    }

    void rejectsInvalidResponses()
    {
        SpotifyModel model;
        QVERIFY(!model.setArtists("no JSON"));
        QVERIFY(!model.setArtists(R"({"error": {"status": 401}})"));
        QCOMPARE(model.rowCount(), 0);
    }

    void needsAnAccessToken()
    {
        SpotifyModel model;
        QSignalSpy errors(&model, &SpotifyModel::error);
        model.update();
        QCOMPARE(errors.count(), 1);
    }
};

QTEST_GUILESS_MAIN(TestSpotifyModel)
#include "spotify_model_test.moc"
