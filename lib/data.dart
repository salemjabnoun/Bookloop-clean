import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_error.dart';
import 'daily_quotes.dart';
import 'email_check.dart' as email_check;
import 'format.dart';
import 'images.dart';
import 'seed.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

/// How a generated cover is painted when a book has no photo.
class CoverSpec {
  final Color bg;
  final Color fg;
  final Color accent;
  final bool band; // coloured band at the top carrying the author name
  final bool circle; // big accent disc in the middle
  final bool serifTitle;

  const CoverSpec({
    required this.bg,
    required this.fg,
    required this.accent,
    this.band = false,
    this.circle = false,
    this.serifTitle = true,
  });

  factory CoverSpec.fromSpine(Color spine) {
    final light = spine.computeLuminance() > 0.5;
    return CoverSpec(
      bg: spine,
      fg: light ? AppColors.ink : Colors.white,
      accent: light ? AppColors.brick : AppColors.ochre,
    );
  }
}

enum BookStatus { available, borrowedByYou, yours, onLoan, unavailable }

enum ReadingStatus { reading, wantToRead, finished }

class Person {
  final String id;
  final String name;
  final String info;
  final String? avatarId; // photo in `images/`

  const Person({required this.id, required this.name, required this.info, this.avatarId});

  String get first => name.split(' ').first;

}

class Book {
  final String id;
  final String title;
  final String author;
  final Person ownerPerson;
  final bool mine;
  final String category;
  final String condition;
  final int pages;
  final String description;
  final CoverSpec cover;
  final Color spine;
  final String? asset; // bundled cover image id
  final String? coverId; // uploaded cover photo, in `images/`
  final bool available; // owner is lending it
  final DateTime? createdAt;
  final DateTime? dueAt; // when it's on loan and I'm involved
  BookStatus status;

  /// Bundled cover images in `assets/covers/`.
  static const _covers = {
    '5am', 'atomic', 'attention', 'cheese', 'digital', 'dormir', 'vertueux', 'worry',
    'sapiens', 'etranger', 'thinking', 'republique', 'lovelanguages', 'artofwar',
    'marsvenus', 'clearthinking', 'harrypotter', 'profsheureux', 'pistachio', 'finish',
    'feelgood', 'voleuse', 'dopamine', 'nestressez', 'riennest', 'naval',
  };
  static const _webpCovers = {
    'apology', 'zikola', 'petitprince', 'cleancode', '1984', 'animalfarm',
    'chickensoup', 'verbaljudo', 'brain', 'millenuits',
  };

  String? get coverAsset {
    final a = asset;
    if (a == null) return null;
    if (_covers.contains(a)) return 'assets/covers/$a.png';
    if (_webpCovers.contains(a)) return 'assets/covers/$a.webp';
    return null;
  }

  /// First name of the owner, or "You".
  String get owner => mine ? 'You' : ownerPerson.first;
  String get ownerFull => ownerPerson.name;
  String get ownerInfo => ownerPerson.info;

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.ownerPerson,
    required this.category,
    required this.condition,
    required this.pages,
    required this.description,
    required this.spine,
    this.mine = false,
    this.asset,
    this.coverId,
    this.available = true,
    this.createdAt,
    this.dueAt,
    this.status = BookStatus.available,
  }) : cover = CoverSpec.fromSpine(spine);


  /// Cover-only book for the welcome screen (shown before anyone logs in).
  factory Book.showcase(String id, String title, String author, int spine) => Book(
        id: id,
        title: title,
        author: author,
        ownerPerson: const Person(id: '', name: 'BookLoop', info: ''),
        category: '',
        condition: '',
        pages: 0,
        description: '',
        spine: Color(spine),
        asset: id,
      );
}

enum RequestState { pending, accepted, declined, cancelled }

class BookRequest {
  final String id;
  final Person personRef;
  final String message;
  final Book book;
  final int lengthDays;
  final String place;
  final DateTime createdAt;
  RequestState state;

  BookRequest({
    required this.id,
    required this.personRef,
    required this.message,
    required this.book,
    required this.lengthDays,
    required this.place,
    required this.createdAt,
    this.state = RequestState.pending,
  });

  String get person => personRef.name;
  String get personInfo => personRef.info;
  String get when => ago(createdAt);
  String get length => weeksLabel(lengthDays);

}

class Loan {
  final String id;
  final Book book;
  final bool borrowed; // true: I borrowed it; false: I lent it
  final Person personRef;
  final String phone;
  final DateTime outAt;
  final DateTime dueAt;
  final String place;
  final int lengthDays;
  bool returned;

  Loan({
    required this.id,
    required this.book,
    required this.borrowed,
    required this.personRef,
    required this.phone,
    required this.outAt,
    required this.dueAt,
    required this.place,
    required this.lengthDays,
    this.returned = false,
  });

  String get otherPerson => personRef.name;
  String get otherFirst => personRef.first;
  String get out => dayMonth(outAt);
  String get due => dayMonth(dueAt).toUpperCase();
  String get length => '${(lengthDays / 7).round()} wk';
  int get daysLeft => daysFrom(dueAt);
  int get overdueDays => daysLeft < 0 ? -daysLeft : 0;

  /// The lender marks a loan returned; demo students can't, so their borrowers do.
  bool get canMarkReturned => !borrowed || personRef.id.startsWith('seed_');

}

class Quote {
  final String id;
  final String text;
  final String book; // empty when the quote has no book
  final String? author;
  final String? page;
  final String? note;
  final String? dailyDate;

  const Quote({
    required this.id,
    required this.text,
    this.book = '',
    this.author,
    this.page,
    this.note,
    this.dailyDate,
  });

  /// "Book · Author · p. 12", or just the author, or '' without reference.
  String get sourceLine => [
        if (book.isNotEmpty) book,
        if (author != null && author!.isNotEmpty) author!,
        if (page != null && page!.isNotEmpty) 'p. $page',
      ].join(' · ');
}

class DailyQuote {
  final DateTime date;
  final String text;
  final String author;
  final String work;
  final String era;
  final String source;
  final bool saved;
  final bool liked;
  final DailyQuote? yesterday;
  final int campusBooks;

  const DailyQuote({
    required this.date,
    required this.text,
    required this.author,
    required this.work,
    required this.era,
    required this.source,
    this.saved = false,
    this.liked = false,
    this.yesterday,
    this.campusBooks = 0,
  });

  String get workLine => work == 'attributed' ? era : '$work · $era';

}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String year;
  final String? programme;
  final String phone;
  final List<String> genres;
  final int number;
  final DateTime createdAt;
  final String? avatarId;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.year,
    required this.programme,
    required this.phone,
    required this.genres,
    required this.number,
    required this.createdAt,
    this.avatarId,
  });

  String get info => [year, ?programme].join(' · ');
  String get cardNumber => 'BL-${createdAt.year}-${number.toString().padLeft(4, '0')}';

}

/// Result of the live email check during sign-up.
class EmailVerdict {
  final bool ok;
  final String? reason;
  final String? suggestion;
  const EmailVerdict(this.ok, {this.reason, this.suggestion});
}

/// Everything step 1 of sign-up collects; sent with the genres in step 2.
class SignUpDraft {
  final String name;
  final String email;
  final String password;
  final String year;
  final String phone;
  const SignUpDraft({
    required this.name,
    required this.email,
    required this.password,
    required this.year,
    required this.phone,
  });
}

// ---------------------------------------------------------------------------
// App state, backed by Firebase (Authentication + Cloud Firestore).
//
// Firestore layout (rules in /firestore.rules):
//   users/{uid}                  public profile: name, year, genres, number…
//   users/{uid}/private/data     email, phone, favorites, reading, dailyLikes
//   users/{uid}/quotes/{id}      saved quotes
//   books/{id}                   a book on campus; `loan` is set while it's out
//   requests/{id}                borrow requests (fromId → toId)
//   loans/{id}                   accepted requests, with both phone numbers
//   images/{id}                  small JPEGs (avatars, covers)
//   meta/counters, meta/seed     library-card numbers; seed marker
// ---------------------------------------------------------------------------

/// Where failures of background actions are reported (set by the app).
final messengerKey = GlobalKey<ScaffoldMessengerState>();
final navigatorKey = GlobalKey<NavigatorState>();

/// Where toasts float: just above the tab bar on the main screens (the
/// Scaffold already lifts them over it), above the bottom buttons elsewhere.
EdgeInsets toastMargin() {
  final pageOnTop = navigatorKey.currentState?.canPop() ?? false;
  return EdgeInsets.fromLTRB(24, 0, 24, pageOnTop ? 100 : 12);
}

typedef _Doc = Map<String, dynamic>;

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  UserProfile? user;
  bool get signedIn => user != null;

  String get userName => user?.name ?? '';
  String get firstName => userName.split(' ').first;

  static const allGenres = [
    'Novels',
    'Science fiction',
    'Arabic literature',
    'Poetry',
    'Self-help',
    'Psychology',
    'Relationships',
    'Health',
    'Biography',
    'History',
    'Philosophy',
    'Technology',
    'Academic',
  ];
  static const years = ['1st year', '2nd year', '3rd year', 'Final year', 'Master'];
  static const _conditions = ['Like new', 'Good', 'Worn'];
  static const _places = ['Library hall', 'Library', 'Cafeteria', 'Amphi A', 'Amphi B'];
  static const _spines = [0xFFEFE1C9, 0xFFD9B99B, 0xFFB7C4A3, 0xFFA9B8C9, 0xFFE0B48A, 0xFF7A4F2C, 0xFF43301F];
  static final _phonePattern = RegExp(r'^\+?[0-9 ]{8,16}$');

  /// Genres picked at sign-up (or the draft selection while signing up).
  final Set<String> genres = {};

  List<Book> books = [];
  final Set<String> favoriteIds = {};
  final Map<String, ReadingStatus> reading = {};
  List<BookRequest> received = [];
  List<BookRequest> sent = [];
  List<Loan> loans = [];
  List<Quote> quotes = [];
  DailyQuote? daily;

  Timer? _midnight;

  // Raw documents, kept in sync by the listeners below.
  String? _uid;
  final _subs = <StreamSubscription<dynamic>>[];
  Map<String, _Doc> _users = {};
  Map<String, _Doc> _books = {};
  Map<String, _Doc> _reqTo = {};
  Map<String, _Doc> _reqFrom = {};
  Map<String, _Doc> _lent = {};
  Map<String, _Doc> _borrowed = {};
  Map<String, _Doc> _quotes = {};
  _Doc? _private;
  final Set<String> _loaded = {};
  Completer<void>? _ready;

  // -------------------------------------------------------------------------
  // Session
  // -------------------------------------------------------------------------

  /// Restores a saved session. Returns true when the user is logged in.
  Future<bool> restoreSession() async {
    final u = await _auth.authStateChanges().first;
    if (u == null) return false;
    try {
      await _attach(u.uid).timeout(const Duration(seconds: 20));
    } catch (_) {
      // Offline start: whatever the cache had is shown.
    }
    unawaited(_refreshPrivate(u.uid));
    unawaited(_checkVerified());
    return signedIn;
  }

  /// Starts listening to everything the signed-in student can see.
  Future<void> _attach(String uid) {
    if (_uid == uid && _ready != null) return _ready!.future;
    _detach();
    _uid = uid;
    final ready = _ready = Completer<void>();

    void got(String what, bool fromServer, {bool hasData = true}) {
      if (fromServer || hasData) _loaded.add(what);
      if (_loaded.containsAll(const {'users', 'private', 'books'}) && !ready.isCompleted) ready.complete();
      _rebuild();
    }

    void failed(Object e) {
      if (!ready.isCompleted) ready.complete();
    }

    Map<String, _Doc> docs(QuerySnapshot<_Doc> s) => {for (final d in s.docs) d.id: d.data()};

    _subs.addAll([
      _db.collection('users').snapshots(includeMetadataChanges: true).listen((s) {
        _users = docs(s);
        got('users', !s.metadata.isFromCache, hasData: _users.containsKey(uid));
      }, onError: failed),
      _db.doc('users/$uid/private/data').snapshots(includeMetadataChanges: true).listen((s) {
        _private = s.data();
        got('private', !s.metadata.isFromCache, hasData: s.exists);
      }, onError: failed),
      _db.collection('books').snapshots(includeMetadataChanges: true).listen((s) {
        _books = docs(s);
        got('books', !s.metadata.isFromCache, hasData: s.docs.isNotEmpty);
      }, onError: failed),
      _db.collection('requests').where('toId', isEqualTo: uid).snapshots().listen((s) {
        _reqTo = docs(s);
        _rebuild();
      }, onError: failed),
      _db.collection('requests').where('fromId', isEqualTo: uid).snapshots().listen((s) {
        _reqFrom = docs(s);
        _rebuild();
      }, onError: failed),
      _db.collection('loans').where('lenderId', isEqualTo: uid).snapshots().listen((s) {
        _lent = docs(s);
        _rebuild();
      }, onError: failed),
      _db.collection('loans').where('borrowerId', isEqualTo: uid).snapshots().listen((s) {
        _borrowed = docs(s);
        _rebuild();
      }, onError: failed),
      _db.collection('users/$uid/quotes').snapshots().listen((s) {
        _quotes = docs(s);
        _rebuild();
      }, onError: failed),
    ]);
    return ready.future;
  }

  void _detach() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _uid = null;
    _ready = null;
    _loaded.clear();
    _users = {};
    _books = {};
    _reqTo = {};
    _reqFrom = {};
    _lent = {};
    _borrowed = {};
    _quotes = {};
    _private = null;
    user = null;
    books = [];
    favoriteIds.clear();
    reading.clear();
    received = [];
    sent = [];
    loans = [];
    quotes = [];
    daily = null;
    genres.clear();
    _midnight?.cancel();
    _verifyTimer?.cancel();
    awaitingVerification = false;
  }

  /// Runs a Firebase call and turns its errors into [AppException]s.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<EmailVerdict> checkEmail(String email) async {
    final r = await email_check.checkEmail(email);
    return EmailVerdict(r.ok, reason: r.reason, suggestion: r.suggestion);
  }

  Future<void> signUp(SignUpDraft d) async {
    final g = genres.where(allGenres.contains).toList();
    if (g.isEmpty) throw const AppException('Pick at least one genre.', field: 'genres');
    final cred = await _guard(() => _auth.createUserWithEmailAndPassword(email: d.email.trim(), password: d.password));
    final account = cred.user!;
    try {
      await _ensureSeeded();
      final uid = account.uid;
      await _createProfile(
        uid,
        name: d.name,
        email: d.email,
        year: d.year,
        phone: d.phone,
        genres: g,
      );
      await _attachOrFail(uid);
    } catch (e) {
      // Don't leave a login without a profile behind: they can simply retry.
      try {
        await account.delete();
      } catch (_) {}
      await _auth.signOut();
      _detach();
      throw AppException.from(e);
    }
  }

  /// Writes a new student's profile and takes the next library-card number.
  Future<void> _createProfile(
    String uid, {
    required String name,
    required String email,
    required String year,
    required String phone,
    required List<String> genres,
  }) =>
      _db.runTransaction((tx) async {
        final counters = _db.doc('meta/counters');
        final n = (((await tx.get(counters)).data()?['users'] as num?)?.toInt() ?? 0) + 1;
        tx.set(counters, {'users': n});
        tx.set(_db.doc('users/$uid'), {
          'name': name.trim().replaceAll(RegExp(r'\s+'), ' '),
          'year': year,
          'programme': null,
          'genres': genres,
          'number': n,
          'avatar': null,
          'createdAt': Timestamp.now(),
        });
        tx.set(_db.doc('users/$uid/private/data'), {
          'email': email.trim().toLowerCase(),
          'phone': phone.trim(),
          'favorites': <String>[],
          'reading': <String, String>{},
          'dailyLikes': <String>[],
        });
      });

  /// "sami.ben-salah@x.tn" → "Sami Ben Salah".
  static String _nameFromEmail(String email) {
    final words = email.split('@').first.split(RegExp(r'[._\-+0-9]+')).where((w) => w.isNotEmpty).toList();
    final name = words.map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');
    if (name.isEmpty) return 'New Student';
    return words.length == 1 ? '$name Student' : name;
  }

  /// Loads everything; gives up with a clear message instead of waiting forever.
  Future<void> _attachOrFail(String uid) async {
    try {
      await _attach(uid).timeout(const Duration(seconds: 25));
    } on TimeoutException {
      // Shown below if the profile still isn't there.
    }
    if (!signedIn) throw const AppException('BookLoop could not load your account. Check your connection and try again.');
    unawaited(_refreshPrivate(uid));
  }

  /// The phone's offline copy can be older than the server's: read the
  /// private profile (shelf, favourites) once more, straight from Firestore.
  Future<void> _refreshPrivate(String uid) async {
    try {
      final fresh = await _db.doc('users/$uid/private/data').get(const GetOptions(source: Source.server));
      if (_uid == uid && fresh.exists) {
        _private = fresh.data();
        _rebuild();
      }
    } catch (_) {}
  }

  Future<void> logIn(String email, String password) async {
    final cred = await _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));
    final account = cred.user!;
    try {
      // Accounts added by hand in the Firebase console have no profile yet:
      // give them one (name from the email; they can change it in Profile).
      final profile = await _db.doc('users/${account.uid}').get(const GetOptions(source: Source.server));
      if (!profile.exists) {
        await _ensureSeeded();
        await _createProfile(
          account.uid,
          name: _nameFromEmail(account.email ?? email),
          email: account.email ?? email,
          year: years.first,
          phone: '',
          genres: const ['Novels', 'Self-help'],
        );
      }
      await _attachOrFail(account.uid);
    } catch (e) {
      await logOut();
      throw AppException.from(e);
    }
  }

  Future<void> logOut() async {
    _detach();
    notifyListeners();
    await _auth.signOut();
  }

  /// Firebase emails a link to choose a new password.
  Future<void> requestPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  bool get emailVerified => _auth.currentUser?.emailVerified ?? true;
  String get authEmail => _auth.currentUser?.email ?? user?.email ?? '';

  /// True once the student asked for a confirmation link and until it is
  /// opened: only then does the app show that it is waiting.
  bool awaitingVerification = false;

  /// Emails the confirmation link, then waits for it to be opened. Nothing is
  /// sent until the student asks for it.
  Future<void> sendVerification() async {
    try {
      await _auth.currentUser!.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        throw const AppException('A link was sent a moment ago. Check your inbox, or try again in a few minutes.');
      }
      throw AppException.from(e);
    } catch (e) {
      throw AppException.from(e);
    }
    awaitingVerification = true;
    _verifyWatchStart = DateTime.now();
    notifyListeners();
    unawaited(_checkVerified());
  }

  /// Lending and borrowing need a confirmed address (also in firestore.rules).
  void _requireVerified() {
    if (!emailVerified) throw const AppException('Confirm your email first to lend and borrow books.');
  }

  /// Called once, when the student's email has just been confirmed.
  VoidCallback? onEmailVerified;

  Timer? _verifyTimer;
  bool _checkingVerified = false;
  DateTime _verifyWatchStart = DateTime.now();

  /// The link is opened outside the app and Firebase doesn't push the result,
  /// so once a link was requested the app asks by itself: every 3 seconds at
  /// first, every 15 seconds after ten minutes, until the address is confirmed.
  /// Without a pending request it checks just once (app start and resume).
  Future<void> _checkVerified() async {
    final account = _auth.currentUser;
    if (_checkingVerified || account == null || !signedIn || emailVerified) return;
    _checkingVerified = true;
    _verifyTimer?.cancel();
    try {
      await account.reload().timeout(const Duration(seconds: 10));
      // The security rules read `email_verified` from the login token: get a
      // new one so lending and borrowing work straight away.
      if (emailVerified) await _auth.currentUser?.getIdToken(true).timeout(const Duration(seconds: 10));
    } catch (_) {
      // Offline: the next check will tell.
    } finally {
      _checkingVerified = false;
    }
    if (!signedIn || _auth.currentUser?.uid != account.uid) return;
    if (emailVerified) {
      awaitingVerification = false;
      notifyListeners();
      onEmailVerified?.call();
      return;
    }
    if (!awaitingVerification) return;
    // In the background the checks pause; onResume starts them again.
    final life = WidgetsBinding.instance.lifecycleState;
    if (life == AppLifecycleState.paused || life == AppLifecycleState.hidden) return;
    final recent = DateTime.now().difference(_verifyWatchStart) < const Duration(minutes: 10);
    _verifyTimer?.cancel();
    _verifyTimer = Timer(Duration(seconds: recent ? 3 : 15), _checkVerified);
  }

  /// The first account ever created writes the demo students and the
  /// books already on campus (rules only allow this before `meta/seed` exists).
  Future<void> _ensureSeeded() async {
    try {
      if ((await _db.doc('meta/seed').get()).exists) return;
      final now = DateTime.now();
      final writes = <(DocumentReference<_Doc>, _Doc)>[
        for (final (id, name, year, programme, phone) in seedStudents)
          (
            _db.doc('users/seed_$id'),
            {
              'name': name,
              'year': year,
              'programme': programme,
              'genres': ['Novels', 'Self-help'],
              'number': seedStudents.indexWhere((s) => s.$1 == id) + 1,
              'avatar': null,
              'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 60))),
              'phone': phone, // demo numbers: public so their borrowers can see them
            }
          ),
      ];
      var i = 0;
      for (final (id, title, author, owner, category, condition, pages, spine, description) in seedBooks) {
        final out = seedLoans.where((l) => l.$1 == id).firstOrNull;
        writes.add((
          _db.doc('books/$id'),
          {
            'ownerId': 'seed_$owner',
            'title': title,
            'author': author,
            'category': category,
            'condition': condition,
            'pages': pages,
            'description': description,
            'spine': spine,
            'asset': id, // bundled cover image in the app
            'cover': null,
            'available': true,
            'createdAt': Timestamp.fromDate(now.subtract(Duration(days: 40 - i++))),
            'loan': out == null
                ? null
                : {
                    'loanId': null,
                    'borrowerId': 'seed_${out.$2}',
                    'dueAt': Timestamp.fromDate(now.subtract(Duration(days: out.$3)).add(Duration(days: out.$4))),
                  },
          }
        ));
      }
      // Small batches keep each one within the rules' document-lookup limit.
      for (var start = 0; start < writes.length; start += 9) {
        final batch = _db.batch();
        for (final (ref, data) in writes.skip(start).take(9)) {
          batch.set(ref, data);
        }
        await batch.commit();
      }
      await (_db.batch()
            ..set(_db.doc('meta/counters'), {'users': seedStudents.length})
            ..set(_db.doc('meta/seed'), {'at': Timestamp.now()}))
          .commit();
    } catch (_) {
      // Someone else seeded at the same moment: their copy is used.
    }
  }

  // -------------------------------------------------------------------------
  // Turning documents into the models the screens use
  // -------------------------------------------------------------------------

  static DateTime _date(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

  Person _person(String id) {
    final u = _users[id];
    if (u == null) return Person(id: id, name: 'A student', info: '');
    return Person(
      id: id,
      name: u['name'] as String? ?? 'A student',
      info: [?u['year'], ?u['programme']].join(' · '),
      avatarId: u['avatar'] as String?,
    );
  }

  Book _book(String id, _Doc d) {
    final uid = _uid;
    final loan = d['loan'] as Map<String, dynamic>?;
    final mine = d['ownerId'] == uid;
    final borrowedByMe = loan != null && loan['borrowerId'] == uid;
    final status = loan != null
        ? (borrowedByMe ? BookStatus.borrowedByYou : BookStatus.onLoan)
        : mine
            ? BookStatus.yours
            : d['available'] == true
                ? BookStatus.available
                : BookStatus.unavailable;
    return Book(
      id: id,
      title: d['title'] as String? ?? '',
      author: d['author'] as String? ?? '',
      ownerPerson: _person(d['ownerId'] as String? ?? ''),
      mine: mine,
      category: d['category'] as String? ?? '',
      condition: d['condition'] as String? ?? '',
      pages: (d['pages'] as num?)?.toInt() ?? 0,
      description: d['description'] as String? ?? '',
      spine: Color((d['spine'] as num?)?.toInt() ?? 0xFFEFE1C9),
      asset: d['asset'] as String?,
      coverId: d['cover'] as String?,
      available: d['available'] != false,
      createdAt: _date(d['createdAt']),
      dueAt: loan != null && (borrowedByMe || mine) ? _date(loan['dueAt']) : null,
      status: status,
    );
  }

  BookRequest? _request(String id, _Doc r, {required bool received}) {
    final book = bookById(r['bookId'] as String? ?? '');
    if (book == null) return null; // the book was removed
    final message = (r['message'] as String? ?? '').trim();
    return BookRequest(
      id: id,
      personRef: _person((received ? r['fromId'] : r['toId']) as String),
      message: message.isEmpty ? 'No message' : message,
      book: book,
      lengthDays: (r['lengthDays'] as num?)?.toInt() ?? 14,
      place: r['place'] as String? ?? '',
      createdAt: _date(r['createdAt']),
      state: RequestState.values.firstWhere((s) => s.name == r['state'], orElse: () => RequestState.pending),
    );
  }

  Loan? _loan(String id, _Doc l) {
    final book = bookById(l['bookId'] as String? ?? '');
    if (book == null) return null;
    final borrowed = l['borrowerId'] == _uid;
    return Loan(
      id: id,
      book: book,
      borrowed: borrowed,
      personRef: _person((borrowed ? l['lenderId'] : l['borrowerId']) as String),
      // Phones are shared once a request is accepted, i.e. for every loan.
      phone: (borrowed ? l['lenderPhone'] : l['borrowerPhone']) as String? ?? '',
      outAt: _date(l['outAt']),
      dueAt: _date(l['dueAt']),
      place: l['place'] as String? ?? '',
      lengthDays: (l['lengthDays'] as num?)?.toInt() ?? 14,
      returned: l['returnedAt'] != null,
    );
  }

  void _rebuild() {
    final uid = _uid;
    final me = uid == null ? null : _users[uid];
    if (uid == null || me == null) {
      if (user != null) {
        user = null;
        notifyListeners();
      }
      return;
    }
    final p = _private ?? const {};
    user = UserProfile(
      id: uid,
      name: me['name'] as String? ?? '',
      email: p['email'] as String? ?? _auth.currentUser?.email ?? '',
      year: me['year'] as String? ?? '',
      programme: me['programme'] as String?,
      phone: p['phone'] as String? ?? '',
      genres: ((me['genres'] as List?) ?? const []).cast<String>(),
      number: (me['number'] as num?)?.toInt() ?? 0,
      createdAt: _date(me['createdAt']),
      avatarId: me['avatar'] as String?,
    );
    genres
      ..clear()
      ..addAll(user!.genres);

    books = [for (final e in _books.entries) _book(e.key, e.value)]
      ..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
    _byId = {for (final b in books) b.id: b};

    favoriteIds
      ..clear()
      ..addAll(((p['favorites'] as List?) ?? const []).cast<String>().where(_byId.containsKey));
    reading
      ..clear()
      ..addAll({
        for (final e in ((p['reading'] as Map?) ?? const {}).entries)
          if (_byId.containsKey(e.key))
            e.key as String: ReadingStatus.values.firstWhere((s) => s.name == e.value, orElse: () => ReadingStatus.wantToRead),
      });

    int newestFirst(BookRequest a, BookRequest b) => b.createdAt.compareTo(a.createdAt);
    received = [for (final e in _reqTo.entries) ?_request(e.key, e.value, received: true)]..sort(newestFirst);
    sent = [
      for (final e in _reqFrom.entries)
        if (e.value['state'] != 'cancelled') ?_request(e.key, e.value, received: false),
    ]..sort(newestFirst);
    loans = [for (final e in {..._lent, ..._borrowed}.entries) ?_loan(e.key, e.value)]
      ..sort((a, b) => b.outAt.compareTo(a.outAt));

    final q = _quotes.entries.toList()
      ..sort((a, b) => _date(b.value['createdAt']).compareTo(_date(a.value['createdAt'])));
    quotes = [
      for (final e in q)
        Quote(
          id: e.key,
          text: e.value['text'] as String? ?? '',
          book: e.value['book'] as String? ?? '',
          author: e.value['author'] as String?,
          page: e.value['page'] as String?,
          note: e.value['note'] as String?,
          dailyDate: e.value['dailyDate'] as String?,
        ),
    ];

    daily = _dailyFor(DateTime.now());
    if (_midnight == null || !_midnight!.isActive) _scheduleMidnight();
    notifyListeners();
  }

  /// Runs [action]; on failure shows the error, redraws from the last known
  /// data so optimistic changes are undone, and returns false.
  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (e) {
      _report(AppException.from(e).message);
      _rebuild();
      return false;
    }
  }

  void _report(String message) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.brick,
        margin: toastMargin(),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text(message, style: AppText.sans(size: 15, color: Colors.white)),
      ));
  }

  DocumentReference<_Doc> get _me => _db.doc('users/$_uid');
  DocumentReference<_Doc> get _mine => _db.doc('users/$_uid/private/data');

  // -------------------------------------------------------------------------
  // Books
  // -------------------------------------------------------------------------

  Map<String, Book> _byId = {};

  List<Book> get campusBooks => books;
  List<Book> get myBooks => books.where((b) => b.mine).toList(growable: false);

  Book? bookById(String id) => _byId[id];

  /// Available books from other students in the genres picked at sign-up.
  List<Book> get picks {
    final open = books.where((b) => !b.mine && b.status == BookStatus.available).toList();
    final matching = open.where((b) => genres.contains(b.category)).take(10).toList();
    return matching.isNotEmpty ? matching : open.take(10).toList();
  }

  /// Books in my genres added during the last 7 days.
  int get newInMyGenres {
    final week = DateTime.now().subtract(const Duration(days: 7));
    return books
        .where((b) => !b.mine && genres.contains(b.category) && (b.createdAt?.isAfter(week) ?? false))
        .length;
  }

  /// Saves a picked photo in `images/` as part of [batch]; returns its id.
  String _addImage(WriteBatch batch, Uint8List bytes, String contentType) {
    if (bytes.length > ImageStore.maxBytes) {
      throw const AppException('This photo is too large. Pick a smaller one, or crop it.');
    }
    final ref = _db.collection('images').doc();
    batch.set(ref, {'owner': _uid, 'type': contentType, 'data': Blob(bytes), 'createdAt': Timestamp.now()});
    ImageStore.remember(ref.id, bytes);
    return ref.id;
  }

  Future<Book?> lendBook({
    required String title,
    required String author,
    required String category,
    required String condition,
    required String description,
    required bool available,
    Uint8List? coverBytes,
    String? coverType,
  }) =>
      _guard(() async {
        _requireVerified();
        final t = title.trim(), a = author.trim(), d = description.trim();
        if (t.isEmpty) throw const AppException('Add the title so borrowers can find it.', field: 'title');
        if (a.isEmpty) throw const AppException('Add the author, as written on the cover.', field: 'author');
        if (!allGenres.contains(category)) throw const AppException('Pick a category.', field: 'category');
        if (!_conditions.contains(condition)) throw const AppException('Pick a condition.', field: 'condition');
        final batch = _db.batch();
        final cover = coverBytes == null ? null : _addImage(batch, coverBytes, coverType ?? 'image/jpeg');
        final ref = _db.collection('books').doc();
        batch.set(ref, {
          'ownerId': _uid,
          'title': t,
          'author': a,
          'category': category,
          'condition': condition,
          'pages': 0,
          'description': d.isEmpty ? 'No description yet.' : d,
          'spine': _spines[t.codeUnits.fold<int>(0, (x, c) => x + c) % _spines.length],
          'asset': null,
          'cover': cover,
          'available': available,
          'createdAt': Timestamp.now(),
          'loan': null,
        });
        await batch.commit();
        return bookById(ref.id);
      });

  /// Declines the pending requests I received for a book, inside [batch].
  void _declinePendingFor(WriteBatch batch, String bookId, {String? except}) {
    for (final e in _reqTo.entries) {
      if (e.value['bookId'] == bookId && e.value['state'] == 'pending' && e.key != except) {
        batch.update(_db.doc('requests/${e.key}'), {'state': 'declined', 'answeredAt': Timestamp.now()});
      }
    }
  }

  Future<bool> setLending(Book b, bool available) => _run(() async {
        if (available) _requireVerified();
        final batch = _db.batch()..update(_db.doc('books/${b.id}'), {'available': available});
        if (!available) _declinePendingFor(batch, b.id);
        await batch.commit();
      });

  Future<bool> removeBook(Book b) => _run(() async {
        final raw = _books[b.id];
        if (raw?['loan'] != null) {
          throw const AppException('This book is on loan. Mark it as returned before removing it.');
        }
        final batch = _db.batch();
        _declinePendingFor(batch, b.id);
        batch.delete(_db.doc('books/${b.id}'));
        if (raw?['cover'] case final String cover) batch.delete(_db.doc('images/$cover'));
        await batch.commit();
      });

  // Favourites --------------------------------------------------------------
  bool isFavorite(Book b) => favoriteIds.contains(b.id);

  Future<void> toggleFavorite(Book b) async {
    final on = !favoriteIds.contains(b.id);
    on ? favoriteIds.add(b.id) : favoriteIds.remove(b.id);
    notifyListeners();
    await _run(() => _mine.update({
          'favorites': on ? FieldValue.arrayUnion([b.id]) : FieldValue.arrayRemove([b.id]),
        }));
  }

  List<Book> get favorites => [for (final id in favoriteIds) ?bookById(id)];

  // Reading list -------------------------------------------------------------
  List<Book> readingWith(ReadingStatus s) => books.where((b) => reading[b.id] == s).toList(growable: false);
  List<Book> get readingList => books.where((b) => reading.containsKey(b.id)).toList(growable: false);

  Future<void> setReading(Book b, ReadingStatus? s) async {
    s == null ? reading.remove(b.id) : reading[b.id] = s;
    notifyListeners();
    await _run(() => _mine.update({'reading.${b.id}': s?.name ?? FieldValue.delete()}));
  }

  // -------------------------------------------------------------------------
  // Requests & loans
  // -------------------------------------------------------------------------

  int get pendingReceived => received.where((r) => r.state == RequestState.pending).length;

  /// Adds a loan for [bookId] to [batch] and marks the book as out.
  void _addLoan(
    WriteBatch batch, {
    required String bookId,
    required String lenderId,
    required String borrowerId,
    required String requestId,
    required String place,
    required int lengthDays,
    required String lenderPhone,
    required String borrowerPhone,
  }) {
    final now = DateTime.now();
    final due = Timestamp.fromDate(now.add(Duration(days: lengthDays)));
    final loan = _db.collection('loans').doc();
    batch
      ..set(loan, {
        'bookId': bookId,
        'lenderId': lenderId,
        'borrowerId': borrowerId,
        'requestId': requestId,
        'place': place,
        'lengthDays': lengthDays,
        'outAt': Timestamp.fromDate(now),
        'dueAt': due,
        'returnedAt': null,
        'lenderPhone': lenderPhone,
        'borrowerPhone': borrowerPhone,
      })
      ..update(_db.doc('books/$bookId'), {
        'loan': {'loanId': loan.id, 'borrowerId': borrowerId, 'dueAt': due},
      });
  }

  Future<bool> answer(BookRequest r, RequestState s) {
    final previous = r.state;
    r.state = s;
    notifyListeners();
    return _run(() async {
      try {
        final raw = _reqTo[r.id];
        if (raw == null || raw['state'] != 'pending') throw const AppException('This request was already answered.');
        final batch = _db.batch()
          ..update(_db.doc('requests/${r.id}'), {'state': s.name, 'answeredAt': Timestamp.now()});
        if (s == RequestState.accepted) {
          _requireVerified();
          if (_books[r.book.id]?['loan'] != null) {
            throw const AppException('This book is already lent out. Mark it returned first.');
          }
          // One copy, one borrower: the other pending asks are declined.
          _declinePendingFor(batch, r.book.id, except: r.id);
          _addLoan(
            batch,
            bookId: r.book.id,
            lenderId: _uid!,
            borrowerId: raw['fromId'] as String,
            requestId: r.id,
            place: r.place,
            lengthDays: r.lengthDays,
            lenderPhone: user?.phone ?? '',
            borrowerPhone: raw['fromPhone'] as String? ?? '',
          );
        }
        await batch.commit();
      } catch (_) {
        r.state = previous;
        rethrow;
      }
    });
  }

  Future<bool> cancelRequest(BookRequest r) => _run(
      () => _db.doc('requests/${r.id}').update({'state': 'cancelled', 'answeredAt': Timestamp.now()}));

  bool hasSentRequestFor(Book b) => sent.any((r) => r.book.id == b.id && r.state == RequestState.pending);

  BookRequest? sentRequestFor(Book b) {
    for (final r in sent) {
      if (r.book.id == b.id && r.state == RequestState.pending) return r;
    }
    return null;
  }

  /// Demo students answer at once: their books are lent straight away.
  bool isDemoOwner(Book b) => b.ownerPerson.id.startsWith('seed_');

  Future<bool> sendRequest(Book b, {required int lengthDays, required String place, String message = ''}) =>
      _run(() async {
        _requireVerified();
        final raw = _books[b.id];
        if (raw == null) throw const AppException('This book is no longer on campus.');
        if (b.mine) throw const AppException('This is your own book.');
        if (raw['available'] != true) throw const AppException('The owner is not lending this book right now.');
        if (raw['loan'] != null) throw const AppException('Someone is reading this book right now.');
        if (![7, 14, 21].contains(lengthDays)) throw const AppException('Pick 1, 2 or 3 weeks.');
        if (!_places.contains(place)) throw const AppException('Pick a place to meet.');
        if (hasSentRequestFor(b)) throw const AppException('You already asked for this book. Wait for the answer.');
        final ownerId = raw['ownerId'] as String;
        final demo = ownerId.startsWith('seed_');
        final ref = _db.collection('requests').doc();
        final now = Timestamp.now();
        final batch = _db.batch()
          ..set(ref, {
            'bookId': b.id,
            'fromId': _uid,
            'toId': ownerId,
            'lengthDays': lengthDays,
            'place': place,
            'message': message.trim(),
            'fromPhone': user?.phone ?? '',
            'state': demo ? 'accepted' : 'pending',
            'createdAt': now,
            'answeredAt': demo ? now : null,
          });
        if (demo) {
          _addLoan(
            batch,
            bookId: b.id,
            lenderId: ownerId,
            borrowerId: _uid!,
            requestId: ref.id,
            place: place,
            lengthDays: lengthDays,
            lenderPhone: _users[ownerId]?['phone'] as String? ?? '',
            borrowerPhone: user?.phone ?? '',
          );
        }
        await batch.commit();
      });

  Loan? loanFor(Book b) {
    for (final l in loans) {
      if (l.book.id == b.id && !l.returned) return l;
    }
    return null;
  }

  Future<bool> markReturned(Loan l) => _run(() async {
        await (_db.batch()
              ..update(_db.doc('loans/${l.id}'), {'returnedAt': Timestamp.now()})
              ..update(_db.doc('books/${l.book.id}'), {'loan': null}))
            .commit();
      });

  // -------------------------------------------------------------------------
  // Quotes
  // -------------------------------------------------------------------------

  CollectionReference<_Doc> get _myQuotes => _db.collection('users/$_uid/quotes');

  /// A quote can name a book, an author, both, or nothing at all.
  Future<bool> addQuote({required String text, String? book, String? author, String? page, String? note}) =>
      _run(() async {
        final t = text.trim();
        if (t.isEmpty) throw const AppException('Write the quote to save it.', field: 'text');
        String? clean(String? v) => (v ?? '').trim().isEmpty ? null : v!.trim();
        await _myQuotes.add({
          'text': t,
          'book': clean(book) ?? '',
          'author': clean(author),
          'page': clean(page),
          'note': clean(note),
          'dailyDate': null,
          'createdAt': Timestamp.now(),
        });
      });

  Future<void> removeQuote(Quote q) async {
    quotes = quotes.where((x) => x.id != q.id).toList();
    notifyListeners();
    await _run(() => _myQuotes.doc(q.id).delete());
  }

  /// Undo a deletion: the quote is saved again, under the same id.
  Future<void> restoreQuote(int index, Quote q) => _run(() => _myQuotes.doc(q.id).set({
        'text': q.text,
        'book': q.book,
        'author': q.author,
        'page': q.page,
        'note': q.note,
        'dailyDate': q.dailyDate,
        'createdAt': Timestamp.now(),
      }));

  // Quote of the day ----------------------------------------------------------
  bool get dailyLiked => daily?.liked ?? false;
  bool get dailySaved => daily?.saved ?? false;

  /// Same day, same quote for everyone: picked from the local calendar date.
  DailyQuote _dailyFor(DateTime day, {bool withYesterday = true}) {
    final (text, author, work, era) = quoteForDate(day);
    final key = dayKey(day);
    return DailyQuote(
      date: DateTime(day.year, day.month, day.day),
      text: text,
      author: author,
      work: work,
      era: era,
      source: work == 'attributed' ? author : '$author · $work',
      saved: _quotes.containsKey('daily-$key'),
      liked: (((_private ?? const {})['dailyLikes'] as List?) ?? const []).contains(key),
      yesterday: withYesterday ? _dailyFor(day.subtract(const Duration(days: 1)), withYesterday: false) : null,
      campusBooks: books.length,
    );
  }

  /// Picks today's quote (local calendar day) and schedules the next change
  /// for 00:00, so the quote changes exactly at midnight.
  Future<void> loadDaily() async {
    if (!signedIn) return;
    daily = _dailyFor(DateTime.now());
    notifyListeners();
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    if (_uid == null) return;
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    // A second past midnight, so the device clock is surely on the new day.
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), loadDaily);
  }

  /// Called when the app comes back to the foreground: timers don't run while
  /// a phone is asleep, so the date is checked again.
  void onResume() {
    if (!signedIn) return;
    unawaited(_checkVerified());
    final d = daily;
    if (d == null || dayKey(d.date) != dayKey(DateTime.now())) {
      loadDaily();
    } else {
      _scheduleMidnight();
    }
  }

  Future<void> toggleDailyLiked() async {
    final d = daily;
    if (d == null) return;
    final key = dayKey(d.date);
    await _run(() => _mine.update({
          'dailyLikes': d.liked ? FieldValue.arrayRemove([key]) : FieldValue.arrayUnion([key]),
        }));
  }

  Future<void> toggleDailySaved() async {
    final d = daily;
    if (d == null) return;
    final key = dayKey(d.date);
    final ref = _myQuotes.doc('daily-$key');
    await _run(() => d.saved
        ? ref.delete()
        : ref.set({
            'text': d.text,
            'book': d.source,
            'page': null,
            'note': null,
            'dailyDate': key,
            'createdAt': Timestamp.now(),
          }));
  }

  // -------------------------------------------------------------------------
  // Profile
  // -------------------------------------------------------------------------

  Future<void> updateProfile({String? name, String? year, String? phone}) => _guard(() async {
        final public = <String, dynamic>{};
        if (name != null) {
          final n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
          if (n.split(' ').length < 2) throw const AppException('Write your first and last name.', field: 'name');
          public['name'] = n;
        }
        if (year != null) {
          if (!years.contains(year)) throw const AppException('Pick your year of study.', field: 'year');
          public['year'] = year;
        }
        final batch = _db.batch();
        if (public.isNotEmpty) batch.update(_me, public);
        if (phone != null) {
          final p = phone.trim();
          if (p.isNotEmpty && !_phonePattern.hasMatch(p)) {
            throw const AppException('Write the phone number with digits only, e.g. 22 456 789.', field: 'phone');
          }
          batch.update(_mine, {'phone': p});
        }
        await batch.commit();
      });

  Future<bool> saveGenres() => _run(() async {
        final g = genres.where(allGenres.contains).toList();
        if (g.isEmpty) throw const AppException('Pick at least one genre.', field: 'genres');
        await _me.update({'genres': g});
      });

  Future<void> uploadAvatar(Uint8List bytes, String contentType) => _guard(() async {
        final old = user?.avatarId;
        final batch = _db.batch();
        final id = _addImage(batch, bytes, contentType);
        batch.update(_me, {'avatar': id});
        if (old != null) batch.delete(_db.doc('images/$old'));
        await batch.commit();
      });

  Future<void> removeAvatar() => _guard(() async {
        final old = user?.avatarId;
        final batch = _db.batch()..update(_me, {'avatar': null});
        if (old != null) batch.delete(_db.doc('images/$old'));
        await batch.commit();
      });
}
