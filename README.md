# PlenorHub Portal & Landing (`plenorhub-portal`)

Flutter Web merchant portal, platform admin console, and HTML landing page for PlenorHub.

## Architecture

This frontend integrates with two backend services:

- **`plenorhub-backend`** (`https://api.plenorhub.com`) — Merchant portal, product catalog, admin, shipping, payout, and integration endpoints.
- **`kccid-backend`** (`https://auth.bigkpay.com`) — Centralized identity provider for authentication and token issuance.

## Tech Stack

- **Framework:** Flutter Web (Dart 3.x) & HTML5 Landing
- **Auth:** KCC ID (OAuth 2.0 PKCE)
- **Hosting:** Nginx (Tencent Cloud Lighthouse)

## Setup & Local Run

```bash
git clone https://github.com/Antonymunene010/plenorhub-portal.git
cd plenorhub-portal
cp .env.example .env
flutter pub get
flutter run -d chrome
```

## Environment Configuration

Create a `.env` file in the root:

```env
PLENORHUB_API_BASE_URL=https://api.plenorhub.com/api/v1
PLENORHUB_SERVER_URL=https://api.plenorhub.com
PLENORHUB_KCC_ID_BASE_URL=https://auth.bigkpay.com
KCC_CLIENT_ID=bigk_merchant
```

## Build and Deploy

```bash
# Build Merchant Portal
flutter build web --release --dart-define=APP_MODE=merchant -o build/web-merchant

# Build Admin Portal
flutter build web --release --dart-define=APP_MODE=admin -o build/web-admin
```

Merchant and admin release bundles also work on their corresponding UAT hosts:
`ApiConfig` detects `uat-*` hostnames and selects the UAT API/auth endpoints when
no build-time URL override is supplied. Rebuild and deploy the complete bundles,
including assets, rather than replacing the logo on the server alone.

Out-of-stock saves use `out_of_stock`, clear product/variant inventory, and queue
updates for existing Wix links. Deploy the backend with a persistent queue worker
and shared locking cache; see `../plenorhub-backend/docs/wix-outbound-sync.md`.
The portal save confirms the local update, not completion of the queued Wix call.

### Login autofill verification

The login fields share a stable username/password autofill group. Leaving the
form cancels the autofill context; successful login commits it. Test with saved
dummy credentials in the target browser/password manager: focus either field,
select a saved-account suggestion, confirm the matching pair fills, switch focus,
and toggle password visibility. The app never inserts stored passwords on focus.
Native automatic filling versus suggestion-only filling is controlled by the
browser/password manager, not guaranteed by Flutter's autofill hints.

## Project Structure

```text
plenorhub-portal/
├── lib/                     Flutter app source code
├── landing/                 Static HTML5 landing page assets
├── web/                     Flutter web host index & scripts
└── pubspec.yaml             Flutter manifest and dependencies
```

## Platform Repositories

| Repo Name | Component Description |
|---|---|
| `plenorhub-backend` | Shared e-commerce & merchant Laravel API |
| `bigk-app-backend` | Wallet-domain & admin Laravel API backend |
| `bigk-app-admin` | BigK Admin console Flutter web app |
| `bigk-app-frontend` | BigK Wallet Flutter application |
| `kccid-admin` | Central KCC ID administration console |
| `kccid-backend` | Centralized identity and OIDC backend |