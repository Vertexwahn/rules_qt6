#include "spotifymodel.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrl>

SpotifyModel::SpotifyModel(QObject *parent): QAbstractListModel(parent) {}

QHash<int, QByteArray> SpotifyModel::roleNames() const {
    static const QHash<int, QByteArray> names {
        { NameRole, "name" },
        { ImageURLRole, "imageURL" },
        { HrefRole, "href" },
    };
    return names;
}

int SpotifyModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_artists.size();
}

QVariant SpotifyModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid())
        return QVariant();

    const auto artist = m_artists.at(index.row());

    if (role == Qt::DisplayRole || role == NameRole) {
        return artist.value("name").toString();
    }

    if (role == ImageURLRole) {
        const auto images = artist.value("images").toArray();
        return images.isEmpty() ? QString() : images.first().toObject().value("url").toString();
    }

    if (role == HrefRole) {
        return artist.value("href").toString();
    }

    return QVariant();
}

void SpotifyModel::update() {
    if (m_accessToken.isEmpty()) {
        emit error("SpotifyModel::error: The access token is not set.");
        return;
    }

    QNetworkRequest request(QUrl("https://api.spotify.com/v1/me/top/artists?limit=10"));
    request.setRawHeader("Authorization", "Bearer " + m_accessToken.toUtf8());
    auto reply = m_network.get(request);

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        if (reply->error() != QNetworkReply::NoError) {
            emit error(reply->errorString());
            return;
        }
        if (!setArtists(reply->readAll())) {
            emit error("Spotify sent an unexpected response.");
        }
    });
}

bool SpotifyModel::setArtists(const QByteArray &json) {
    const auto artists = QJsonDocument::fromJson(json).object().value("items");
    if (!artists.isArray())
        return false;

    beginResetModel();
    m_artists.clear();
    for (const auto &artist : artists.toArray()) {
        m_artists.append(artist.toObject());
    }
    endResetModel();
    return true;
}
