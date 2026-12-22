# BookLooppppppppppp

Borrow and lend books with other students.

<img src="assets/brand/logo.png" alt="BookLoop logo" width="150">

## Screenshots

<img width="250" alt="5913bd61-286a-4fe2-a51f-c9077fed0560" src="https://github.com/user-attachments/assets/c0821529-5a4a-422f-aae2-03407859cfea" />
<img width="250" alt="be11f4ad-9503-4cc9-bc8e-d7f3520780f7" src="https://github.com/user-attachments/assets/ed08f929-990a-4553-bfaa-0d6985bfe42f" />
<img width="250" alt="f8b47a97-25e6-4265-8c90-6a3fd5147769" src="https://github.com/user-attachments/assets/0551d07b-df11-4f6b-901c-c1808f8b14e6" />

## Backend: Firebase only

BookLoop has no server of its own. The app talks directly to Firebase:

| Firebase service | Used for |
| --- | --- |
| **Authentication** (email + password) | Sign-up, login, logout, session kept on the device, password reset by email link, email confirmation link, brute-force protection |
| **Cloud Firestore** (the database) | Profiles, books, borrow requests, loans, favourites, reading list, quotes, photos |
| **Security rules** (`firestore.rules`) | Who may read and write what: they replace the server's checks |

There is no separate DBMS (no SQLite, no MongoDB): Firestore *is* the database.
Everything runs on the free **Spark** plan. Photos are shrunk on the phone and
stored in Firestore (`images/`), because Cloud Storage now requires the paid
Blaze plan.

### Data model

| Path | Contents | Who can read / write |
| --- | --- | --- |
| `users/{uid}` | name, year, genres, library-card number, avatar | read: signed-in students · write: the student |
| `users/{uid}/private/data` | email, phone, favourites, reading list, liked daily quotes | the student only |
| `users/{uid}/quotes/{id}` | saved quotes | the student only |
| `books/{id}` | a book on campus; `loan` is set while it is out | read: everyone (the login screen counts them) · write: the owner |
| `requests/{id}` | borrow requests | the two students; the owner accepts or declines, the sender cancels |
| `loans/{id}` | accepted requests, with both phone numbers | the two students; the lender marks it returned |
| `images/{id}` | small JPEGs (max 750 KB) | read: signed-in students · write: the uploader |
| `meta/counters`, `meta/seed` | next library-card number; seed marker | read: everyone · write: rules-checked |

Requests, loans and books are live: when a friend asks for your book, it shows
up on your screen without refreshing.

### Behaviour

- A new account starts empty: no quotes (except the quote of the day, which
  you can save), no requests, no loans, no books.
- The first account ever created writes 8 demo students and 29 campus books
  (`lib/seed.dart`). Demo students cannot log in, so their books are lent at
  once when requested, and the borrower marks them returned.
- **Email check** at sign-up, on the phone: syntax, then a DNS lookup (MX,
  falling back to A/AAAA) so `name@thing-that-doesnt-exist.com` is refused,
  plus typo hints (`gmial.com → gmail.com`). Nothing is emailed until the
  student taps **Verify my email**; the app then waits for the link to be
  opened and confirms by itself.
- **Lending and borrowing need a confirmed email**, in the app and in
  `firestore.rules`. Browsing, favourites, reading list and quotes don't.
- **Android backup is off**, so a fresh install always starts on the welcome
  page. Updating the app keeps you logged in.
- **Quote of the day** is picked from public-domain quotes by calendar date, so
  it is the same for everyone and changes at 00:00 (midnight timer, re-checked
  when the app comes back to the foreground).

## Set up and run

First-time Firebase setup (project, login, `flutterfire configure`, deploying
the rules) is in [FIREBASE.md](FIREBASE.md). Then:

```powershell
flutter run                      # phone / emulator / chrome
flutter build apk --release      # APK in build/app/outputs/flutter-apk/
```

### Local testing without a Firebase project

The Firebase emulators run everything on your PC (needs Java 21+, e.g. the
one inside Android Studio):

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
firebase emulators:start --project demo-bookloop
```

```powershell
flutter run -d chrome --dart-define=USE_EMULATOR=true
```

The emulator UI at http://localhost:4000 shows the accounts and documents.

### Tests

```powershell
flutter test       # models, daily quote, Firebase error messages, email syntax
```

## Brand

`assets/brand/` holds the logo (SVG + PNG, dark and light tiles): an open book
inside a circular arrow, the loop a book travels when it is lent, read,
returned and lent again. The same mark is drawn in code by `lib/logo.dart` and
is used for the web favicon/PWA icons and the Android/iOS launcher icons.
