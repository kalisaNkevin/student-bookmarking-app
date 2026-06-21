// SBA — Flutter port of the student-bookmarking-app (RN).
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/supabase.dart';
import 'services/notification_service.dart';
import 'services/sharing_service.dart';
import 'providers/bookmark_provider.dart';
import 'providers/lock_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/add_bookmark_sheet.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/splash_screen.dart';

/// Global messenger so deep-link / auth errors can show a SnackBar.
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Global navigator so shared content can open the add sheet from anywhere.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // supabase_flutter throws from its internal deep-link handler when an
  // email-confirmation link is expired/reused. Catch it and show a friendly
  // message instead of an unhandled exception.
  final prevOnError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('flow state') ||
        msg.contains('code verifier') ||
        msg.contains('flow_state_not_found')) {
      scaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text('That confirmation link expired or was already used. '
              'Please sign in.'),
        ),
      );
      return true; // handled
    }
    return prevOnError?.call(error, stack) ?? false;
  };

  await initSupabase();
  await NotificationService.init();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => BookmarkProvider()),
        ChangeNotifierProvider(create: (_) => LockProvider()),
      ],
      child: const SBAApp(),
    ),
  );
}

class SBAApp extends StatefulWidget {
  const SBAApp({super.key});

  @override
  State<SBAApp> createState() => _SBAAppState();
}

class _SBAAppState extends State<SBAApp>
    with WidgetsBindingObserver {
  bool _showSplash = true;
  String? _pendingShare;
  StreamSubscription<String>? _shareSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initSharing();
  }

  void _initSharing() {
    // Cold start via share → queue it until the splash finishes.
    getInitialSharedText().then((text) {
      if (text != null) {
        _pendingShare = text;
        resetSharing();
        if (!_showSplash) _openShare();
      }
    });
    // Shared while running → open immediately.
    _shareSub = sharedTextStream().listen((text) {
      _pendingShare = text;
      _openShare();
    });
  }

  void _openShare() {
    final text = _pendingShare;
    if (text == null) return;
    _pendingShare = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = navigatorKey.currentContext;
      if (ctx != null) showAddBookmarkSheet(ctx, initialText: text);
    });
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-lock when the app leaves the foreground.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      context.read<LockProvider>().relock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final locked = context.watch<LockProvider>().isLocked;
    // Keep ThemeProvider aware of the OS brightness for 'system' mode.
    final platformBrightness =
        MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => theme.setSystemBrightness(platformBrightness));

    return MaterialApp(
      title: 'SBA',
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: theme.isDark ? Brightness.dark : Brightness.light,
      ),
      // Splash first; then overlay the lock above the entire navigator
      // (incl. pushed routes) so re-locking covers whatever screen is open.
      builder: (context, child) {
        if (_showSplash) {
          return SplashScreen(onDone: () {
            setState(() => _showSplash = false);
            _openShare(); // handle a share that launched the app from cold
          });
        }
        return locked ? const LockScreen() : child!;
      },
      home: const HomeScreen(),
    );
  }
}
