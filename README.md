# MyIAM Firebase Flutter Sample

[MyIAM](https://myiam.io) is a cloud-based identity and access management service. It provides authentication features such as login, signup, and token management for your applications.

This is a sample Flutter app that demonstrates how to integrate MyIAM with Firebase services (Auth, Firestore, Cloud Functions), built by following the [Firebase Flutter Quickstart](https://myiam.io/docs/quickstart/firebase-flutter) guide.

## Project Structure

```
firebase-flutter-sample/
├── flutter-app/          # Flutter mobile app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── firebase_options.dart
│   │   ├── providers/
│   │   └── screens/
│   ├── env.json          # MyIAM configuration
│   └── pubspec.yaml
│
└── firebase/             # Firebase backend
    ├── functions/
    │   ├── src/index.ts  # mintFirebaseToken Cloud Function
    │   └── .env          # MyIAM API credentials
    ├── firestore.rules
    ├── storage.rules
    └── firebase.json
```

## Prerequisites

- [MyIAM](https://myiam.io) service with an OAuth2 client registered
- [Firebase Console](https://console.firebase.google.com) project created
- Flutter SDK, Node.js 20+, Firebase CLI installed

## Getting Started

### 1. Set up Firebase

```bash
dart pub global activate flutterfire_cli

cd flutter-app
flutter pub get
flutterfire configure --project=YOUR_FIREBASE_PROJECT
```

### 2. Configure Cloud Function environment

Create `firebase/functions/.env`:

```
MYIAM_API_KEY=YOUR_API_KEY
MYIAM_SERVICE_UID=YOUR_SERVICE_UID
```

### 3. Configure MyIAM for Flutter

Update `flutter-app/env.json`:

```json
{
  "SERVICE_UID": "YOUR_SERVICE_UID",
  "OAUTH2_CLIENT_ID": "YOUR_OAUTH2_CLIENT_ID",
  "API_KEY": "YOUR_API_KEY",
  "REDIRECT_SCHEME": "myiamfirebase",
  "REDIRECT_HOST": "oauth2callback"
}
```

### 4. Install Cloud Function dependencies

```bash
cd firebase/functions
npm install
npm run build
```

### 5. Run with emulators (local development)

```bash
# Terminal 1: Firebase emulators
cd firebase
firebase emulators:start

# Terminal 2: Flutter app
cd flutter-app
flutter run --dart-define=USE_EMULATOR=true
```

### 6. Deploy to production

```bash
cd firebase
firebase deploy --only functions,firestore:rules,storage
```

Remove `--dart-define=USE_EMULATOR=true` when running the Flutter app in production.
