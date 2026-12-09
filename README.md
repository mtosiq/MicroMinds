# MicroMinds

## Architecture

Application code uses MVVM with Provider for viewmodel state:

- `lib/src/models/` contains domain/data models.
- `lib/src/services/` wraps external services such as Firebase Auth and recipe APIs.
- `lib/src/viewmodels/` owns screen state and application operations.
- `lib/src/views/` contains presentation widgets, grouped by feature.
- `lib/theme/` contains shared app styling.

Views call viewmodels through Provider; viewmodels use services and expose
state to the views. `main.dart` initializes dependencies and registers the
app-wide viewmodels.

## App features

- Recipe discovery and search use TheMealDB and require an internet connection.
- Recipe details can be saved or added to cooking history.
- Pantry, meal plan, grocery list, workout notes, dietary preferences, and
  notification inbox are stored locally with shared preferences.
- Water intake is tracked locally and resets each day.
- The recipe helper uses Groq for cooking and recipe conversations. Add your
  key to `.env` as JSON, for example
  `{"GROQ_API_KEY":"your_api_key"}`, then run
  `flutter run --dart-define-from-file=.env`. In VS Code, select
  `MicroMinds (Groq)` in Run and Debug. `.env` is ignored by Git. A key embedded
  in a client app can be extracted; use a backend proxy for production apps
  rather than shipping a Groq API key in the app.

## Firebase setup

- Enable **Email/Password** in Firebase Authentication to use sign-up, sign-in,
  password reset, and sign-out.
  
- The FlutterFire options and Android Firebase config are for the configured
  Firebase project. Reconfigure them with FlutterFire CLI when using another
  project. iOS also needs its matching `GoogleService-Info.plist` added to the
  Runner target in Xcode.
- The app connects authenticated users' kitchen collections and daily water
  intake to the `foodrecipe-c1c33-default-rtdb` Realtime Database at
  `users/{uid}/kitchen`. Signed-out kitchen data remains on-device. Deploy the
  included owner-only rules with
  `firebase deploy --only database --project foodrecipe-c1c33`.
- FCM requests notification permission at runtime, registers for a messaging
  token, handles foreground and opened notifications, and registers a
  background message handler. Configure APNs credentials in Firebase for iOS
  push delivery. Retrieve a device token with
  `FirebaseMessagingService.instance.getToken()` when connecting a backend.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
