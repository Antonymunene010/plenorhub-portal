# PlenorHub Frontend

Flutter web frontend for the PlenorHub merchant portal and PlenorHub platform-admin console.

## What this frontend talks to

This frontend currently integrates with two backend services:

- **`../backend`** — the PlenorHub backend for merchant portal, catalog, admin, shipping, payout, and integration flows
- **`kccid`** — the standalone identity provider used for authentication and token issuance

It does **not** use the old shared backend as its default auth target.

## Tech Stack

- **Framework:** Flutter Web (Dart)
- **Auth:** KCC ID using OAuth-style authorization code flow with PKCE
- **Application backend:** `../backend`
- **Hosting:** Firebase Hosting

## Features

- Merchant dashboard
- Product management
- Order management
- Shipping and pickup address management
- Staff management
- Merchant settings and payout configuration
- Shopify and Wix integrations
- PlenorHub platform-admin mode for authorized admin users
- English and Chinese localization

## Authentication model

Authentication is handled by the standalone `kccid` service.

### Current flow

1. The frontend sends credentials + PKCE challenge to `kccid`
2. `kccid` returns an authorization code
3. The frontend exchanges that code for tokens through `kccid`
4. The frontend calls the PlenorHub backend with the issued bearer token
5. The backend validates the token and derives merchant/admin access from centralized claims

### Important frontend auth variables

The frontend reads configuration from `frontend/.env`.

Key variables:

- `PLENORHUB_API_BASE_URL`
- `PLENORHUB_SERVER_URL`
- `PLENORHUB_KCC_ID_BASE_URL`
- `KCC_CLIENT_ID`

### Recommended values

- `PLENORHUB_API_BASE_URL` → PlenorHub backend API base URL
- `PLENORHUB_SERVER_URL` → PlenorHub backend server root URL
- `PLENORHUB_KCC_ID_BASE_URL` → standalone `kccid` base URL
- `KCC_CLIENT_ID` → usually `bigk_merchant`

## Setup

### Prerequisites

- Flutter SDK 3.x+
- Firebase CLI

### Installation

```text
git clone https://github.com/Antonymunene010/plenorhub.git
cd plenorhub/frontend
cp .env.example .env
flutter pub get
flutter run -d chrome
```

## Environment example

Example shape of the frontend environment:

```text
PLENORHUB_API_BASE_URL=https://your-plenorhub-backend.example.com/api/v1
PLENORHUB_SERVER_URL=https://your-plenorhub-backend.example.com
PLENORHUB_KCC_ID_BASE_URL=https://your-kccid.example.com
KCC_CLIENT_ID=bigk_merchant
```

## Build and deploy

```text
cd frontend
flutter build web --release
firebase deploy --only hosting
```

## Hosting notes

- `firebase.json` lives in `frontend/firebase.json`
- `.firebaserc` lives in `frontend/.firebaserc`
- the published directory is `build/web` relative to `frontend/`
- if CI deploys from repo root, use `frontend/` as the working directory or point to `frontend/firebase.json`

## Project structure

```text
frontend/
├── lib/
│   ├── main.dart            App entry point
│   ├── config/              API and environment configuration
│   ├── data/                Static data and constants
│   ├── services/            Auth, merchant API, admin API, settings
│   ├── theme/               Merchant design system and theme tokens
│   └── ui/                  Screens, shell, and widgets
├── assets/                  Images and bundled assets
├── l10n/                    Localization resources
├── web/                     Flutter web host files
├── firebase.json            Firebase Hosting config
└── pubspec.yaml             Flutter package definition
```

## Related repos

| Repo | Description |
|---|---|
| `../backend` | PlenorHub backend used by this frontend |
| `../../kccid` | Standalone identity provider |
| `../../bigk-admin` | BigK admin repository |
| `../../bigk-wallet` | End-user wallet app |

## Notes

- This frontend now expects standalone KCC ID authentication.
- The default auth target should be `kccid`, not the PlenorHub backend itself.
- Merchant and admin authorization is enforced by backend token validation and centralized claims.
- Historical references to the old shared backend have been intentionally removed from this guide so it reflects the current architecture.