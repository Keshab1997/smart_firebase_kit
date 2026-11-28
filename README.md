# smart_firebase_kit

Safe-Boot Firebase kit for Flutter — never crashes without `google-services.json`, guest → email account linking over the REST Identity API, Firestore user-data store with test fake, and Play-Store-compliant account deletion (EN + বাংলা):

- **`FirebaseSafeBoot.initialize()`** — boots Firebase but **returns a result instead of throwing** when config is absent (CI, web previews, fresh clones); your app keeps working offline with `offlineReason` telling you why
- **`SmartFirebaseAuthController`** — Identity Toolkit REST auth (no `firebase_auth` plugin, no extra Gradle work): **guest sign-in, email sign-up/sign-in, and guest → email linking** that keeps the same UID so user data survives
- **Token lifecycle handled** — session persists, `ensureValidIdToken()` auto-refreshes expired tokens
- **`FirestoreUserStore`** — minimal per-user document store: `LiveCloudFirestoreStore` in production, `InMemoryFirestoreUserStore` in widget tests
- **Account deletion built in** — `deleteAccountAndCloudData()` wipes auth user + Firestore subcollections + local state (Play Store data-deletion requirement)
- **UI included** — `FirebaseAuthSheet` (guest/email flows) and `FirebaseAccountCard`; EN / বাংলা via `FirebaseKitStrings.bn()`

## Install

```yaml
dependencies:
  smart_firebase_kit:
    git:
      url: https://github.com/Keshab1997/smart_firebase_kit.git
      ref: main
```

## Quick Start

```dart
import 'package:smart_firebase_kit/smart_firebase_kit.dart';

// 1) Safe boot — never crashes an unconfigured build:
final boot = await FirebaseSafeBoot.initialize();
// boot.isReady == false? App still runs, just offline.

// 2) Auth controller (REST — works even on web/CI):
final auth = await SmartFirebaseAuthController.create(
  webApiKey: boot.webApiKey,        // null -> controller stays unconfigured, no crash
);

await auth.signInAsGuest();                       // instant anonymous start
// ... later, user wants to keep data across devices:
await auth.linkGuestToEmail(email: e, password: p);  // same UID, data preserved

// 3) Drop-in auth UI:
FirebaseAuthSheet(controller: auth, strings: const FirebaseKitStrings.bn());
FirebaseAccountCard(controller: auth);

// 4) Per-user cloud data (users/<uid>/<subcollection>):
final store = LiveCloudFirestoreStore();   // or InMemoryFirestoreUserStore() in tests

// 5) Play Store account deletion (auth user + cloud data + local session):
await auth.deleteAccountAndCloudData(
  userStore: store,
  subcollectionsToWipe: const ['notes', 'sync_records'],
);
```

Widget tests: `InMemoryFirestoreUserStore()` + `create(httpClient: mockClient)` — no Firebase project needed.

## API

| Symbol | What it does |
|---|---|
| `FirebaseSafeBoot.initialize({options, webApiKeyOverride})` → `FirebaseBootResult` | crash-proof boot; `isReady`, `webApiKey`, `offlineReason` |
| `SmartFirebaseAuthController.create({webApiKey, httpClient})` | `signInAsGuest`, `signUpWithEmail`, `signInWithEmail`, `linkGuestToEmail`, `ensureValidIdToken`, `signOut`, `deleteAccountAndCloudData` |
| `isConfigured`, `isSignedIn`, `isAnonymousGuest`, `isBusy`, `lastError`, `session` | live state for UI |
| `FirestoreUserStore` / `LiveCloudFirestoreStore` / `InMemoryFirestoreUserStore` | user-document port, live + test fake |
| `FirebaseAuthSheet` / `FirebaseAccountCard` | Material 3 auth UI |
| `FirebaseKitStrings` / `.bn()` | all labels, English / বাংলা |
