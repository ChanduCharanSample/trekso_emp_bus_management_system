# trekso_employee_app

Flutter client for the Trekso Employee Bus Management System.

## Running against the Laravel backend

The API prefix is `/api/v1`. The default base URL is configured for the Android
emulator host loopback:

```text
http://10.0.2.2:8000/api/v1
```

Override it for another target (physical device, iOS simulator, or a hosted
backend) with a compile-time define:

```sh
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Useful targets:

- Android emulator: `http://10.0.2.2:8000/api/v1`
- iOS simulator: `http://127.0.0.1:8000/api/v1`
- Physical device: `http://<your-computer-lan-ip>:8000/api/v1`

### Android local HTTP

`android/app/src/main/AndroidManifest.xml` includes the `INTERNET` permission.
Cleartext HTTP is enabled only in `android/app/src/debug/AndroidManifest.xml`
for local development. Debug and profile builds should use HTTPS for anything
other than local development; release builds keep Android's secure default.

### iOS local HTTP (App Transport Security)

iOS blocks plain HTTP by default. For local development in the iOS Simulator,
override the base URL with `API_BASE_URL=http://127.0.0.1:8000/api/v1` and, in
the Debug configuration only, add an App Transport Security exception such as
`NSAppTransportSecurity` -> `NSAllowsLocalNetworking = true` to
`ios/Runner/Info.plist`. Do not enable `NSAllowsArbitraryLoads` for production;
use HTTPS outside local development.

## Authentication notes

- Login uses `POST /api/v1/login` with email and password and stores only the
  Sanctum access token in `flutter_secure_storage`. Passwords are never stored.
- Startup verifies any stored token through `GET /api/v1/profile` before
  selecting a dashboard from backend-provided roles.
- Logout calls `POST /api/v1/logout` with the Bearer token and always clears the
  local session, even if the server cannot be reached.
- The backend does not yet expose a registration endpoint. The registration
  screen performs local validation only and never sends a request or creates an
  account.
