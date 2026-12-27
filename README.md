<p align="center">
  <img src="lib/assets/logo.jpeg" alt="ReviewCard Logo" width="120" />
</p>

<h1 align="center">ReviewCard</h1>

<p align="center">
  Material 3 Flutter app (Android-first) to convert Google Maps business links into dynamic Kutt short links, local Level-H QR codes, visit stats, and print-ready review cards.
</p>

## Features

- **Google Maps → Review Link:** Converts Maps links via Productmate with mandatory place confirmation.
- **Dynamic Short Links & Stats:** Creates, updates (`PATCH`), deletes (`DELETE`), and tracks scan analytics via self-hosted Kutt v2.
- **Account Sync:** Email/password auth (Better Auth) and cloud link sync with sequential Kutt hydration.
- **Print-Ready Cards:** Light & Dark TrustHero-style front/back card preview exported as ~300 DPI CR80 PNGs.

## Prerequisites

- **Flutter SDK** (`>= 3.47.0` / Dart `>= 3.14.4`) & Android toolchain
- **Backend API (Required):** Set up and run [be-google-review-card](https://github.com/mcqeems/be-google-review-card) first for authentication and user link storage
- **Self-Hosted Kutt Server:** Base URL and API key (*Settings → API Key*)

## Quick Start

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Create `.env` from `.env.example`:**
   ```bash
   cp .env.example .env
   ```
   Fill in your values (`KEY=VALUE`, no quotes/braces):
   ```env
   BACKEND_BASE_URL=http://10.0.2.2:3000
   KUTT_BASE_URL=https://your-kutt-domain.com
   KUTT_API_KEY=your_kutt_api_key
   PRODUCTMATE_BASE_URL=https://productmate.com
   ```
   > Use `http://10.0.2.2:3000` on an Android Emulator, your LAN IP (`http://192.168.x.x:3000`) on a physical Android phone, or your deployed HTTPS backend URL.

3. **Run the app:**
   ```bash
   # Android (recommended)
   flutter run --dart-define-from-file=.env

   # Linux desktop
   flutter run -d linux --dart-define-from-file=.env
   ```
   > **Note:** Running directly in Chrome (`-d chrome`) is blocked by Productmate's missing CORS headers; test on Android or Linux desktop.

4. **Build Android Release APK:**
   ```bash
   flutter build apk --release --dart-define-from-file=.env
   ```
