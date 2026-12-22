# Linking BookLoop to your Firebase project

About 10 minutes, once. Everything stays on the free Spark plan.

## 1. In the Firebase console (browser)

1. Go to https://console.firebase.google.com and click **Create a project**.
   Name it `bookloop`. Google Analytics is not needed.
2. **Build → Authentication → Get started → Sign-in method → Email/Password →
   Enable → Save.**
3. **Build → Firestore Database → Create database.** Pick a location close to
   you (e.g. `eur3 (europe-west)`), then **Start in production mode**. The real
   rules are deployed in step 2.
4. Optional: **Authentication → Templates** lets you change the sender name
   and language of the confirmation and password-reset emails.

## 2. In PowerShell, from the BookLoop folder

```powershell
firebase login
```

```powershell
flutterfire configure --project=YOUR-PROJECT-ID --platforms=android,web
```

This replaces `lib/firebase_options.dart` with your project's keys. The
project ID is shown in the console under **Project settings**. If
`flutterfire` is not found, run it as
`dart pub global run flutterfire_cli:flutterfire configure ...`.

```powershell
firebase use YOUR-PROJECT-ID
```

```powershell
firebase deploy --only firestore
```

This uploads `firestore.rules`. Without them nobody can read or write
anything.

## 3. Build the APK

```powershell
flutter build apk --release
```

```powershell
Copy-Item build\app\outputs\flutter-apk\app-release.apk $HOME\Desktop\BookLoop.apk -Force
```

Send `BookLoop.apk` to your friends: it works from anywhere, on any network.
The first account created fills the campus with the 29 demo books.

## Useful places in the console

- **Authentication → Users**: every account, whether its email is confirmed,
  and a menu to reset a password or disable an account.
- **Firestore Database → Data**: every document (books, requests, loans…).
- **Firestore Database → Rules**: the deployed rules, with a test playground.
- **Usage**: the free plan allows 50,000 reads and 20,000 writes a day, far
  more than a class needs.
