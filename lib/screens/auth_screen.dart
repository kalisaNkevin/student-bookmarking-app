// Sign in / sign up screen — gateway to Supabase cloud sync.
// (RN used Alert.prompt in Settings; this is a proper cross-platform form.)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../design/tokens.dart';
import '../providers/bookmark_provider.dart';
import '../providers/theme_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pw = _password.text;

    // Confirm-password check applies only to the Create account flow.
    if (_isSignUp && pw != _confirm.text) {
      setState(() {
        _error = 'Passwords do not match.';
        _info = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final provider = context.read<BookmarkProvider>();
    final email = _email.text.trim();
    final err = _isSignUp
        ? await provider.signUp(email, pw)
        : await provider.signIn(email, pw);

    if (!mounted) return;
    setState(() => _busy = false);

    if (err != null) {
      setState(() => _error = err);
    } else if (_isSignUp && !provider.isSignedIn) {
      // Email-confirmation flow: signed up but no active session yet.
      setState(() => _info = 'Check your email to confirm your account.');
    } else {
      Navigator.of(context).pop();
    }
  }

  bool _popped = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<ThemeProvider>().colors;

    // If sign-in completes while this screen is open (e.g. the email-confirm
    // deep link returns to the app), dismiss back to the bookmarks list.
    final signedIn = context.watch<BookmarkProvider>().isSignedIn;
    if (signedIn && !_popped) {
      _popped = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }

    InputDecoration field(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.textSecondary),
      filled: true,
      fillColor: colors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.accent, width: 1.5),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors.backgroundGradient,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          foregroundColor: colors.text,
          title: Text(
            _isSignUp ? 'Create account' : 'Sign in',
            style: AppType.sh2.copyWith(color: colors.text),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.lg),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: kPrimary,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        // The logo PNG has wide transparent margins, so render it
                        // larger than the square and clip — the glyph then fills
                        // roughly half the badge instead of looking tiny.
                        child: OverflowBox(
                          maxWidth: 200,
                          maxHeight: 200,
                          child: Image.asset(
                            'assets/icon/splash_logo.png',
                            width: 200,
                            height: 200,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    Text(
                      _isSignUp ? 'Create account' : 'Welcome back',
                      textAlign: TextAlign.center,
                      style: AppType.sh2.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      'Sync your bookmarks across devices.',
                      textAlign: TextAlign.center,
                      style: AppType.body.copyWith(color: colors.textSecondary),
                    ),
                    const SizedBox(height: Spacing.xl),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textCapitalization: TextCapitalization.none,
                      style: TextStyle(color: colors.text),
                      cursorColor: colors.accent,
                      decoration: field('Email'),
                    ),
                    const SizedBox(height: Spacing.md),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      style: TextStyle(color: colors.text),
                      cursorColor: colors.accent,
                      decoration: field('Password'),
                    ),
                    // Confirm password — only on the Create account flow.
                    if (_isSignUp) ...[
                      const SizedBox(height: Spacing.md),
                      TextField(
                        controller: _confirm,
                        obscureText: true,
                        style: TextStyle(color: colors.text),
                        cursorColor: colors.accent,
                        onSubmitted: (_) => _busy ? null : _submit(),
                        decoration: field('Confirm password'),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: Spacing.md),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppType.caption.copyWith(color: colors.danger),
                      ),
                    ],
                    if (_info != null) ...[
                      const SizedBox(height: Spacing.md),
                      Text(
                        _info!,
                        textAlign: TextAlign.center,
                        style: AppType.caption.copyWith(color: colors.success),
                      ),
                    ],
                    const SizedBox(height: Spacing.xl),
                    ElevatedButton(
                      onPressed: _busy ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.accent,
                        disabledBackgroundColor: colors.accent.withValues(
                          alpha: 0.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _isSignUp ? 'Sign up' : 'Sign in',
                              style: AppType.bodyMedium.copyWith(
                                color: Colors.white,
                              ),
                            ),
                    ),
                    const SizedBox(height: Spacing.md),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _isSignUp = !_isSignUp;
                              _error = null;
                              _info = null;
                              _confirm.clear();
                            }),
                      child: Text(
                        _isSignUp
                            ? 'Have an account? Sign in'
                            : 'No account? Sign up',
                        style: TextStyle(color: colors.accent),
                      ),
                    ),
                    // Trailing spacer biases the centered block upward so it
                    // doesn't sit so close to the bottom edge.
                    const SizedBox(height: Spacing.xl4),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
