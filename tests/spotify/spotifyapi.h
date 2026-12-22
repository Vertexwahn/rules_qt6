#ifndef SPOTIFYAPI_H
#define SPOTIFYAPI_H

#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QOAuth2AuthorizationCodeFlow>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class SpotifyAPI: public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool isAuthenticated READ isAuthenticated WRITE setAuthenticated NOTIFY isAuthenticatedChanged)
    Q_PROPERTY(QString clientId READ clientId WRITE setClientId NOTIFY clientIdChanged)

public:
    SpotifyAPI(QObject *parent = nullptr);

    void setAuthenticated(bool isAuthenticated) {
        if (m_isAuthenticated != isAuthenticated) {
            m_isAuthenticated = isAuthenticated;
            emit isAuthenticatedChanged();
        }
    }

    bool isAuthenticated() const {
        return m_isAuthenticated;
    }

    // By default the value of the environment variable SPOTIFY_CLIENT_ID
    QString clientId() const;
    void setClientId(const QString& clientId);

    QNetworkReply* getTopArtists();

public slots:
    void authorize();

signals:
    void isAuthenticatedChanged();
    void clientIdChanged();
    void error(const QString &errorString);

private:
    QNetworkAccessManager m_network;
    QOAuth2AuthorizationCodeFlow m_oauth2;
    bool m_isAuthenticated;
};

#endif // SPOTIFYAPI_H
