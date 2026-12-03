# vendora_mobile — Guide

Flutter 3.41 / Dart 3.11 client for the Vendora backend. Android + iOS. Mirrors `../vendora-frontend` features.
Workspace rules (TDD, git, Karpathy principles): `../CLAUDE.md`. Roadmap + status: `../PLAN.md` (Phases 0–4 are mobile).

## Commands
- Deps: `flutter pub get` · Lint: `flutter analyze` (target: 0 issues) · Tests: `flutter test`
- Run on Android emulator against local backend: `flutter run --dart-define=BASE_URL=http://10.0.2.2:8080 --dart-define=STRIPE_KEY=<pk_test from .env>`
  (planned: `--dart-define-from-file=.env.development.json`). `localhost` does not work from the emulator.

## Stack
dio (API) · flutter_riverpod 2 (state) · go_router (navigation) · flutter_secure_storage (tokens) · flutter_stripe (PaymentSheet) · easy_localization (EN/TR, `assets/i18n/`) · cached_network_image.

## Current structure (`lib/`)
```
core/api        api_client (Dio provider), auth_interceptor (Bearer + refresh on 401), endpoints
core/config     app_config (BASE_URL, STRIPE_KEY via --dart-define)
core/models     api_response, auth_response, cart, category, order, product
core/services   auth, cart, order, product
core/router     app_router (auth redirect; no role routing yet)
core/theme      app_colors, app_theme (light/dark, Material 3)
features/auth        login (+TOTP), register, forgot_password
features/individual  products, product_detail, cart, checkout, orders, order_detail, profile, shell
features/shared      providers (auth, cart), widgets (login_prompt)
```

## Target architecture (apply to new and touched code)
- Feature-first: `features/<x>/data` (repository, talks to dio) · `domain` (immutable models, freezed + json_serializable) · `presentation` (AsyncNotifier + screens/widgets).
- Screens don't call services in `initState`; they `ref.watch` an AsyncNotifier and render `AsyncValue` (loading / error with retry / data).
- Errors: map DioException → typed `AppException`; show i18n messages, never `e.toString()`.
- UI: use theme tokens (`ThemeExtension`) and shared widgets; no inline `Color(...)`, no hardcoded strings, prices via `intl` NumberFormat.
- Tests: repository tests with `http_mock_adapter`, notifier tests with `ProviderContainer` + `mocktail`, widget tests per screen, golden tests for shared widgets.

## Backend contract
- Auth: `/api/auth/mobile/{login,refresh,logout,verify-totp}`; tokens in body; send `Authorization: Bearer`.
- Payment: create order → `POST /api/payments/payment-intent?orderId=` → `clientSecret` → PaymentSheet. Webhook finalises the order.
- Responses wrapped in `ApiResponse<T>` (`payload`); pages are `RestPageableEntity<T>`.

## Known gotchas (fix list in ../PLAN.md)
- Android: `MainActivity` must extend `FlutterFragmentActivity` and use an AppCompat/MaterialComponents theme for flutter_stripe.
- `LogInterceptor` currently logs tokens/passwords — must be debug-only and masked.
- Refresh has no single-flight lock; logout doesn't reset the cart provider.
- Checkout doesn't send `addressId` yet.
- `.env*` files are gitignored and hold `BASE_URL` / `STRIPE_KEY` — never print or commit them.
