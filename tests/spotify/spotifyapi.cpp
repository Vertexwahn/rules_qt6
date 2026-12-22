#include "spotifyapi.h"

#include <QDesktopServices>
#include <QHostAddress>
#include <QUrl>

SpotifyAPI::SpotifyAPI(QObject *parent): QObject(parent), m_isAuthenticated(false) {
    m_oauth2.setAuthorizationUrl(QUrl("https://accounts.spotify.com/authorize"));
#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
    m_oauth2.setTokenUrl(QUrl("https://accounts.spotify.com/api/token"));
    m_oauth2.setRequestedScopeTokens({"user-top-read"});
#else
    m_oauth2.setAccessTokenUrl(QUrl("https://accounts.spotify.com/api/token"));
    m_oauth2.setScope("user-top-read");
#endif
    m_oauth2.setClientIdentifier(qEnvironmentVariable("SPOTIFY_CLIENT_ID"));

    // Authorization code flow with PKCE, which needs no client secret
    m_oauth2.setPkceMethod(QOAuth2AuthorizationCodeFlow::PkceMethod::S256);

    // The port is only open during the login, as RFC 8252 (section 8.3) recommends: authorize() opens it, the redirect
    // from Spotify closes it. Later requests of the browser, e.g. for /favicon.ico, would only cause warnings of Qt.
    m_replyHandler.close();
    connect(&m_replyHandler, &QOAuthHttpServerReplyHandler::callbackReceived,
            &m_replyHandler, &QOAuthHttpServerReplyHandler::close);
    m_oauth2.setReplyHandler(&m_replyHandler);

    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::statusChanged, this, [this](QAbstractOAuth::Status status) {
        setAuthenticated(status == QAbstractOAuth::Status::Granted);
    });
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::requestFailed, this, [this]() {
        emit error(tr("The authorization with Spotify failed."));
    });
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::tokenChanged, this, &SpotifyAPI::accessTokenChanged);
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::clientIdentifierChanged, this, &SpotifyAPI::clientIdChanged);
    connect(&m_oauth2, &QOAuth2AuthorizationCodeFlow::authorizeWithBrowser, this, &QDesktopServices::openUrl);
}

QString SpotifyAPI::accessToken() const {
    return m_oauth2.token();
}

QString SpotifyAPI::clientId() const {
    return m_oauth2.clientIdentifier();
}

void SpotifyAPI::setClientId(const QString& clientId) {
    m_oauth2.setClientIdentifier(clientId);
}

void SpotifyAPI::authorize() {
    // The redirect URI is http://127.0.0.1:8000/ - it has to be registered in the Spotify dashboard
    if (!m_replyHandler.isListening() && !m_replyHandler.listen(QHostAddress::LocalHost, 8000)) {
        emit error(tr("Port 8000 is in use, it is needed for the redirect from Spotify."));
        return;
    }
    m_oauth2.grant();
}
