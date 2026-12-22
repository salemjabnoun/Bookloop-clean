import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'firebase_setup.dart';
import 'logo.dart';
import 'screens/main_shell.dart';
import 'screens/welcome_screen.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  await initFirebase();
  runApp(const BookLoopApp());
}

class BookLoopApp extends StatelessWidget {
  const BookLoopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BookLoop',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      home: const AuthGate(),
    );
  }
}

/// Shows the app when a session exists, the welcome screen otherwise, and a
/// splash while a saved session is being restored.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  final state = AppState.instance;
  bool _restoring = true;
  bool _wasSignedIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.addListener(_onState);
    state.onEmailVerified = () {
      if (mounted) showToast(context, 'Email confirmed. Thanks!');
    };
    state.restoreSession().whenComplete(() {
      if (mounted) setState(() => _restoring = false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    state.removeListener(_onState);
    state.onEmailVerified = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Timers pause while the phone sleeps: re-check the quote of the day.
    if (s == AppLifecycleState.resumed) state.onResume();
  }

  void _onState() {
    final signedIn = state.signedIn;
    if (signedIn != _wasSignedIn) {
      _wasSignedIn = signedIn;
      // Logging in or out: drop login/sign-up/detail pages on top of the gate.
      navigatorKey.currentState?.popUntil((r) => r.isFirst);
      if (!signedIn) ShellController.reset();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) return const _Splash();
    return state.signedIn ? const MainShell() : const WelcomeScreen();
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.walnut,
      body: Center(child: LogoMark(size: 96, light: true)),
    );
  }
}
