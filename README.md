# LearnRelay

LearnRelay is a Flutter learning app with offline course data and an API-backed
student account.

## Run

```sh
flutter pub get
flutter run
```

The API base defaults to `https://jobs-task-api.bornocode.com/api/v1`. Override
it for another environment with `--dart-define=API_BASE=https://your-api/api/v1`.

## Authentication

The sign-in screen supports student registration, password reset, and Google
sign-in. Signed-in users can review active sessions and sign out from all
devices in Learning & sync settings. Access-token refresh is handled
automatically when the API returns `TOKEN_EXPIRED`.

Google sign-in requires OAuth client IDs from the Google Cloud project that is
also trusted by the API:

- Web: pass
  `--dart-define=GOOGLE_WEB_CLIENT_ID=...` and add the app's local/deployed
  origins to the OAuth client's Authorized JavaScript origins.
- Android: pass
  `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`; configure the Android OAuth
  client with the app package name and signing certificate SHA-1.
- iOS: pass both `GOOGLE_IOS_CLIENT_ID=...` and
  `GOOGLE_SERVER_CLIENT_ID=...`, and complete the Google Sign-In iOS URL-scheme
  setup.

For example, run web sign-in on a fixed local origin with:

```sh
flutter run -d chrome --web-hostname localhost --web-port 7357 \
  --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id
```
