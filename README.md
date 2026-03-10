# PlenorHub

Merchant management dashboard for the BigK marketplace — manage products, orders, shipping, staff, and analytics.

## Tech Stack

- **Framework:** Flutter Web (Dart)
- **Auth:** KCC ID (OAuth 2.0 + PKCE)
- **Backend:** `../backend` with `kcc-backend` still available as the temporary fallback path during cutover
- **Hosting:** Firebase Hosting

## Features

- 📊 **Dashboard** — Sales overview, order stats, revenue tracking
- 📦 **Products** — Create/edit products, variants, images, categories
- 🛒 **Orders** — Order management, status updates, dispatch
- 🚚 **Shipping** — Carrier configuration, shipping options, pickup addresses
- 👥 **Staff** — Add/manage merchant staff with role-based access
- 💳 **Payouts** — View earnings, request payouts, payment details
- 📈 **Analytics** — Sales trends, top products, revenue reports
- 🔗 **Integrations** — Shopify & Wix product import/sync
- 🏪 **Admin Panel** — Platform-wide merchant management (PlenorHub admins)
- 🌍 **Localization** — English and Chinese support

## Setup

### Prerequisites

- Flutter SDK (3.x+)
- Firebase CLI

### Installation

```bash
git clone https://github.com/Antonymunene010/plenorhub.git
cd plenorhub/frontend
cp .env.example .env
flutter pub get
flutter run -d chrome
```

## Build & Deploy

```bash
cd frontend
flutter build web
firebase deploy
```

## Environment

The frontend reads configuration from `frontend/.env`.

Key variables:

- `PLENORHUB_API_BASE_URL`
- `PLENORHUB_SERVER_URL`
- `PLENORHUB_KCC_ID_BASE_URL`
- `KCC_CLIENT_ID`

If the PlenorHub backend cutover has not happened yet, keep these values pointed at the current shared production path.

## Project Structure

```
frontend/
├── lib/
│   ├── main.dart            → App entry point
│   ├── config/              → API configuration
│   ├── data/                → Address data and constants
│   ├── services/            → Auth, merchant API, admin API, settings
│   ├── theme/               → Merchant theme tokens
│   └── ui/                  → Screens, shell, and widgets
├── assets/                  → Images and bundled assets
├── l10n/                    → Localization resources
├── web/                     → Flutter web host files
├── firebase.json            → Firebase Hosting config
└── .env.example             → Frontend environment template
```

## Related Repos

| Repo | Description |
|---|---|
| `../backend` | Repo-owned PlenorHub backend |
| [kcc-backend](https://github.com/CoderWangariMwangi/kcc-backend) | Temporary shared backend fallback |
| [bigk-wallet](https://github.com/CoderWangariMwangi/bigk-wallet) | Wallet App |
| [bigk-admin](https://github.com/CoderWangariMwangi/bigk-admin) | Admin Console |
