#include "spotifyapi.h"

#include <QDesktopServices>
#include <QNetworkRequest>
#include <QOAuthHttpServerReplyHandler>
#include <QUrl>

SpotifyAPI::SpotifyAPI(QObject *parent): QObject(parent), m_isAuthenticated(false) {
    m_oauth2.setNetworkAccessManager(&m_network);
    m_oauth2.setAuthorizationUrl(QUrl("https://accounts.spotify.com/authorize"));
    m_oauth2.setAccessTokenUrl(QUrl("https://accounts.spotify.com/api/token"));
    m_oauth2.setScope("user-top-read");
    m_oauth2.setClientIdentifier(qEnvironmentVariable("SPOTIFY_CLIENT_ID"));

    // Authorization code flow with PKCE, which needs no client secret
    m_oauth2.setPkceMethod(QOAuth2AuthorizationCodeFlow::PkceMethod::S256);

    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::statusChanged, this, [this](QAbstractOAuth::Status status) {
        setAuthenticated(status == QAbstractOAuth::Status::Granted);
    });
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::requestFailed, this, [this]() {
        emit error(tr("The authorization with Spotify failed."));
    });
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::clientIdentifierChanged, this, &SpotifyAPI::clientIdChanged);
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::authorizeWithBrowser, this, &QDesktopServices::openUrl);
}

QString SpotifyAPI::clientId() const {
    return m_oauth2.clientIdentifier();
}

void SpotifyAPI::setClientId(const QString& clientId) {
    m_oauth2.setClientIdentifier(clientId);
}

void SpotifyAPI::authorize() {
    // By default there is a QOAuthOobReplyHandler, i.e. replyHandler() is not null
    if (!qobject_cast<QOAuthHttpServerReplyHandler*>(m_oauth2.replyHandler())) {
        // The redirect URI is http://127.0.0.1:8000/ - it has to be registered in the Spotify dashboard
        auto *replyHandler = new QOAuthHttpServerReplyHandler(8000, this);
        if (!replyHandler->isListening()) {
            delete replyHandler;
            emit error(tr("Port 8000 is in use, it is needed for the redirect from Spotify."));
            return;
        }
        m_oauth2.setReplyHandler(replyHandler);
    }
    m_oauth2.grant();
}

QNetworkReply* SpotifyAPI::getTopArtists() {
    QNetworkRequest request(QUrl("https://api.spotify.com/v1/me/top/artists?limit=10"));
    request.setRawHeader("Authorization", "Bearer " + m_oauth2.token().toUtf8());
    return m_network.get(request);
}
