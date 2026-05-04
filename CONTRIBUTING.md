# Contributing to Hyper Racing

## Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/hyper_racing_mobile.git
cd hyper_racing
```

## Setup secrets

Copy the example secrets file and fill in your Appwrite values:

```bash
cp lib/core/config/app_secrets.example.dart lib/core/config/app_secrets.dart
```

Then open `lib/core/config/app_secrets.dart` and replace `YOUR_PROJECT_ID_HERE` with your real Appwrite Project ID.

## Branch naming

Use these conventions for new branches:

- `feature/screen-name`
- `fix/bug-description`
- `chore/update-dependency`

## Important rules

- Never commit `lib/core/config/app_secrets.dart`.
- Never commit Android signing keystore files (`*.jks`, `*.keystore`, `*.pfx`) or `key.properties`.
- Never commit `google-services.json` or `GoogleService-Info.plist`.

## Dev test panel

The dev test panel is available under `lib/features/dev/`.
Only use this panel in debug mode, and do not rely on it for production behavior.

## Run locally

Install dependencies and launch the app:

```bash
flutter pub get
flutter run
```
