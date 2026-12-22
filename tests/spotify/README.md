# Spotify demo

Shows your top artists on Spotify. It uses `qt_qml_module` for a QML module with C++ types (`SpotifyAPI` and
`SpotifyModel`) and Qt Network Authorization (OAuth 2) for the login.

The code is based on an example of the [Qt 6 QML Book](https://www.qt.io/product/qt6/qml-book/ch13-networking-authentication)
([source](https://github.com/qmlbook/qt6book/tree/main/docs/ch13-networking/src/oauth)),
which is available under the [BSD-3-Clause license](LICENSE).

## How to run?

1. Create an app in the [Spotify dashboard](https://developer.spotify.com/dashboard) and select the Web API
   (the owner of the app [needs Spotify Premium](https://developer.spotify.com/personal/documentation/web-api/concepts/access-tiers)).
   Add exactly this redirect URI (`localhost` does not work): `http://127.0.0.1:8000/`
2. Run the demo with the client ID of your app (a client secret is not needed):

```shell
SPOTIFY_CLIENT_ID=<your client ID> bazel run //spotify:spotify
```

The demo opens your browser to log in to Spotify. Port 8000 has to be free.

The demo is not available on Windows, since the prebuilt Qt for Windows has no Qt Network Authorization.

## How to test?

The test of `SpotifyModel` needs neither a Spotify account nor a network connection:

```shell
bazel test //spotify:spotify_model_test
```
