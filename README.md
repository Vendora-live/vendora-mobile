# vendora_mobile

Flutter client (Android + iOS) for the Vendora e-commerce backend: browse products, cart, Stripe PaymentSheet checkout, orders, profile. EN/TR.

## Prerequisites
- Flutter 3.41 / Dart 3.11, Android Studio (SDK + accepted licenses) or Xcode
- Vendora backend running locally on port 8080 (see `../vendora-backend`)

## Commands
```
flutter pub get
flutter analyze
flutter test
flutter run --dart-define-from-file=.env.development.json
flutter build apk --debug
```

## Configuration (`--dart-define`)
Local files `.env.development.json` / `.env.production.json` are gitignored; never commit them.

| Key | Meaning |
|---|---|
| `BASE_URL` | Backend URL. Default `http://localhost:8080`. |
| `STRIPE_KEY` | Stripe publishable key (`pk_test_...`). No default; if empty, Stripe init is skipped and checkout payment fails. |

Android emulator: `localhost` is the emulator itself, so set `BASE_URL` to `http://10.0.2.2:8080` in `.env.development.json`.
Debug builds allow cleartext HTTP; release builds are HTTPS-only.

Application id / bundle id: `com.vendora.mobile`.
