# LearnRelay

LearnRelay is a cross-platform learning app built with Flutter and Dart. It
helps students discover courses, study lessons, track progress, and keep
learning when they are offline.

## Demo and download

- [Watch the demo video](https://drive.google.com/file/d/1Y07-Edz9jsL3VEWKG9caYznyeVG-W-Gz/view?usp=sharing)
- [Download the Android APK](https://drive.google.com/file/d/11o_VaK7fYncKRHrFSw_YY6T5CwL1wza6/view?usp=sharing)

## Technical overview

The project is organized by feature, with presentation, state, and data-access
responsibilities kept separate:

- **Client and navigation:** Flutter UI with Riverpod for application state and
  GoRouter for named routes, guarded authentication flows, and tab navigation.
- **Feature architecture:** course, lesson, notes, offline learning, sync, and
  authentication features use repositories and a shared `LearningApi`
  contract, keeping UI code independent of HTTP details.
- **Offline-first data:** learning records are cached per account. Native
  builds persist snapshots in SQLite; the web preview uses SharedPreferences.
  Secure Storage protects session data.
- **Reliable synchronization:** local changes enter a durable outbox. The sync
  engine pushes mutations in batches, reconciles server responses, tracks
  cursor-based updates, and preserves conflicts or rejected changes for
  visibility instead of silently discarding them.
- **Network integration:** REST APIs handle account and learning operations;
  WebSocket change notifications can trigger synchronization.
- **Learning experience:** course and lesson browsing, progress and resume
  position tracking, study notes, bookmarks, and downloadable lesson media.
  Lesson formats include articles, video, audio, and PDF.

### Technology

| Area | Technologies |
| --- | --- |
| App | Flutter, Dart, Material UI |
| State and routing | Riverpod, GoRouter |
| Networking | `http`, WebSocket |
| Local data | SQLite (`sqflite`), SharedPreferences, Flutter Secure Storage |
| Learning media | `video_player`, `pdfx`, `url_launcher` |
| Platforms | Android and Web |

### Architecture at a glance

```text
Screens and routes
        |
        v
Riverpod state and feature controllers
        |
        v
Feature repositories -> LearningApi -> REST API / WebSocket
        |
        +---- Account-scoped local snapshot + pending sync outbox
```

## Quality checks

```sh
flutter analyze
flutter test test/widget_test.dart test/core/network/rest_api_auth_test.dart
```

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
