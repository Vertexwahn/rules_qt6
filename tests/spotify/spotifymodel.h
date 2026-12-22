#ifndef SPOTIFYMODEL_H
#define SPOTIFYMODEL_H

#include <QAbstractListModel>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QString>
#include <QtQml/qqmlregistration.h>

class SpotifyModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString accessToken READ accessToken WRITE setAccessToken NOTIFY accessTokenChanged)

public:
    SpotifyModel(QObject *parent = nullptr);

    void setAccessToken(const QString &accessToken) {
        if (m_accessToken != accessToken) {
            m_accessToken = accessToken;
            emit accessTokenChanged();
        }
    }

    QString accessToken() const {
        return m_accessToken;
    }

    enum {
        NameRole = Qt::UserRole + 1,    // The artist's name
        ImageURLRole,                   // The artist's image
        HrefRole,                       // The link to the artist's page
    };

    QHash<int, QByteArray> roleNames() const override;

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;

    // Reads the response of https://api.spotify.com/v1/me/top/artists, returns false if it is invalid
    bool setArtists(const QByteArray &json);

signals:
    void accessTokenChanged();
    void error(const QString &errorString);

public slots:
    void update();

private:
    QNetworkAccessManager m_network;
    QString m_accessToken;
    QList<QJsonObject> m_artists;
};

#endif // SPOTIFYMODEL_H
