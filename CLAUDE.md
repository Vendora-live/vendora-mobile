# vendora_mobile — Guide

Flutter 3.41 / Dart 3.11 client for the Vendora backend. Android + iOS. Mirrors `../vendora-frontend` features.
Workspace rules (TDD, git, Karpathy principles): `../CLAUDE.md`. Roadmap + status: `../PLAN.md` (Phases 0–4 are mobile).

## Commands
- Deps: `flutter pub get` · Lint: `flutter analyze` (target: 0 issues) · Tests: `flutter test`
- Run on Android emulator against local backend: `flutter run --dart-define=BASE_URL=http://10.0.2.2:8080 --dart-define=STRIPE_KEY=<pk_test from .env> --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>` (without the last one the "Continue with Google" buttons are hidden; optional `--dart-define=WEB_URL=http://10.0.2.2:4200` so "Open web panel" reaches the local Angular dev server; default `https://vendora.live`)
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
- Payment: create order → `payOrder()` (checkout + order detail). Stripe: `POST /api/payments/payment-intent?orderId=` → `clientSecret` → PaymentSheet. iyzico: `POST /api/payments/create` → `redirectUrl` in a browser tab, `payment_wait_sheet` polls the order until PAID; never trust the return address. On the emulator run `adb reverse tcp:8080 tcp:8080` and `adb reverse tcp:4200 tcp:4200` first, iyzico sends the browser back to `localhost`.
- Responses wrapped in `ApiResponse<T>` (`payload`); pages are `RestPageableEntity<T>` = `{content, pageNumber, pageSize, totalElement}` (singular, no `totalPages` — `PageableResponse` derives it).
- **The backend is the source of truth.** Before adding or changing a call: read the backend controller (`vendora-backend/.../controllers/impl/Rest*ControllerImpl.java`) for path + method + params, and the DTO (`dto/request`, `dto/response`, `BaseDto` gives `id/createdAt/updatedAt`) for JSON names. Never guess paths or field names.
- All paths live in `lib/core/api/endpoints.dart`. Every service method has a test in `test/core/services/*_service_test.dart` (http_mock_adapter) locking method + path + query/body, and every model a `fromJson` test with a fixture shaped exactly like the backend DTO.

## Known gotchas (fix list in ../PLAN.md)
- Design system: `design-system/vendora/MASTER.md` + `lib/core/theme/vendora_tokens.dart` (`context.tokens`). No `Colors.*`, `Color(0x…)`, `fontSize:`, `BorderRadius.circular(<n>)` or `AppColors.*` under `lib/features`; reuse `lib/features/shared/widgets/`.
- Images: always `resolveImageUrl` (lib/core/utils/image_url.dart) → `AppImage`. Backend sends `categories/x.jfif` (bundled asset), bare filenames (`/uploads/<name>`) or `/uploads/...`.
- Widget/golden tests must pump under `AppTheme.light`/`dark` (shared widgets need `VendoraTokens`); goldens are alchemist CI mode (`test/flutter_test_config.dart`).
- Goldens: Linux is the source (font rendering differs by OS). Every `goldenTest` passes `skip: skipGoldens` (`test/support/goldens.dart`), so Windows runs skip them; GitHub CI compares them. To update: push, let CI fail, download the `linux-goldens` artifact and copy its PNGs over `test/**/goldens/ci/` (never `--update-goldens` on Windows).
- Services must throw `AppException`s or let `DioException` propagate — never plain strings (screens map via `AppException.from`).
- Shell hides the floating nav on `/individual/products/:id`, `/individual/orders/:id`, `/individual/checkout` (they have their own bottom bar).
- Nav has 5 tabs (explore, cart, favorites, orders, account). Redirect rules live in the pure `authRedirect()` (tested in `test/core/router/app_router_test.dart`); new public paths go there.
- Any test that renders `ProductCard`/`ProductTile` needs `...emptySocialOverrides()` (test/support/social_overrides.dart) and, for guests, a fake `authProvider`: the favourites heart reads the wishlist and the session.
- Review / store-review / refund sheets open via `lib/features/shared/sheets/show*Sheet(...)` so any screen can reuse them; keep the signatures.
- `test/core/i18n_keys_test.dart` enforces EN = TR keys. Run `dart format` only on files you changed (formatting the whole tree rewrites ~20 untouched files).
- Android: `MainActivity` must extend `FlutterFragmentActivity` and use an AppCompat/MaterialComponents theme for flutter_stripe.
- Backend `GET /api/products` filters by `search` / `categoryId` (Phase 3 BE-3); `storeId` is still ignored (use `/api/products/store/{id}`).
- Backend 400s carry `exception.errorKey`; show errors with `appExceptionText(e)` (uses `errors.backend.<KEY>` when translated, else the backend message).
- Test code must not read files outside the repo (`../plans/...`): it breaks in worktrees and CI.
- Verify / reset mails link to the web app (`<frontend>/verify-email?token=`, `/reset-password?token=`); App Links on `vendora.live` open them in the app once `assetlinks.json` is served (Phase 6). Locally the link is `localhost:4200`, which the emulator can't reach: click it in Mailpit on the PC, or test the app screen with `adb shell am start -a android.intent.action.VIEW -d "https://vendora.live/verify-email?token=<t>" com.vendora.mobile`.
- Providers for server state that others change (order detail: the seller ships/delivers) must be `autoDispose`, or a revisit shows the cached status and hides status-gated actions (review/refund).
- Notifications: `lib/features/shared/notifications/`. `LiveUpdatesHost` (around the app) keeps the SSE connection while signed in and in front. A new type = `NotificationType` + a case in `notification_views.dart` + EN/TR `notifications.<TYPE>.{title,body}`; providers it makes stale go into `_outdated` in `live_updates.dart`.
- Push (Android only): Firebase sits behind `PushGateway` (`lib/core/push/`, null in tests and off Android); `PushNotifier` registers the phone only while signed in and switched on, `PushHost` opens tapped ones. Uses installation ids (`register()` / `onRegistered`), never the deprecated `getToken()`. `firebase_messaging` 17.2+ needs Flutter 3.44. Texts come from the backend (`PushText`). `google-services.json` is committed on purpose, the service account key never.
- Never run two `flutter test` processes at the same time: they share `build/test_cache` and hang. Use one with `-j 6`.
- Recently viewed (home rail) is device-local like the web: `recentlyViewedProvider` (shared_preferences, max 10, newest first) records from `ProductDetailScreen.initState`; each home rail needs its own `heroScope`.
- Seller panel (`/seller/...`, CORPORATE only): orange accent via `sellerTheme()` in `lib/core/theme/seller_theme.dart`, applied by `SellerShell`; all calls in `SellerService`; strings under `seller.*`.
- `.env*` files are gitignored and hold `BASE_URL` / `STRIPE_KEY` — never print or commit them.
- Google sign-in (`google_sign_in` 7.x): `serverClientId` = the **web** OAuth client id, but Google Cloud also needs an **Android** OAuth client (package `com.vendora.mobile`, SHA-1 of the debug keystore via `cd android && ./gradlew signingReport`; release SHA-1 later) or `authenticate()` fails with a config error. SDK sits behind `GoogleAuthGateway` (tests fake it); "Open web panel" uses `AuthService.createWebHandoff()` → `${WEB_URL}/auth/handoff?code=` (falls back to `/login`).
