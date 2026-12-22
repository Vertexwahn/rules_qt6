#ifndef SPOTIFYAPI_H
#define SPOTIFYAPI_H

#include <QOAuth2AuthorizationCodeFlow>
#include <QOAuthHttpServerReplyHandler>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class SpotifyAPI: public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool isAuthenticated READ isAuthenticated WRITE setAuthenticated NOTIFY isAuthenticatedChanged)
    Q_PROPERTY(QString accessToken READ accessToken NOTIFY accessTokenChanged)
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

    // The access token for the Spotify Web API, empty before the login
    QString accessToken() const;

    // By default the value of the environment variable SPOTIFY_CLIENT_ID
    QString clientId() const;
    void setClientId(const QString& clientId);

public slots:
    void authorize();

signals:
    void isAuthenticatedChanged();
    void accessTokenChanged();
    void clientIdChanged();
    void error(const QString &errorString);

private:
    QOAuthHttpServerReplyHandler m_replyHandler;
    QOAuth2AuthorizationCodeFlow m_oauth2;
    bool m_isAuthenticated;
};

#endif // SPOTIFYAPI_H
