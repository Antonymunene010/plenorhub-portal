# PlenorHub Portal & Landing (`plenorhub-portal`)

Flutter Web merchant portal, platform admin console, and HTML landing page for PlenorHub.

## Architecture

This frontend integrates with two backend services:

- **`plenorhub-backend`** (`https://api.plenorhub.com`) — Merchant portal, product catalog, admin, shipping, payout, and integration endpoints.
- **`kccid-backend`** (`https://auth.bigkpay.com`) — Centralized identity provider for authentication and token issuance.

## Tech Stack

- **Framework:** Flutter Web (Dart 3.x) & HTML5 Landing
- **Auth:** KCC ID (OAuth 2.0 PKCE)
- **Hosting:** Firebase Hosting / Static Nginx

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
flutter build web --release --dart-define=APP_MODE=merchant
cp -r build/web build/web-merchant

# Build Admin Portal
flutter build web --release --dart-define=APP_MODE=admin
cp -r build/web build/web-admin

# Deploy to Firebase Hosting
firebase deploy --only hosting
```

## Project Structure

```text
plenorhub-portal/
├── lib/                     Flutter app source code
├── landing/                 Static HTML5 landing page assets
├── web/                     Flutter web host index & scripts
├── firebase.json            Firebase Hosting configuration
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