// Flutter splash — mirrors the native splash (cyan + logo) and adds the
// app version and developer credit, then hands off to the app.
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../design/tokens.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _version = '';
  bool _fadeIn = false;

  @override
  void initState() {
    super.initState();
    _load();
    // Fade the text in shortly after the (identical) native splash hands off.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 150), () {
        if (mounted) setState(() => _fadeIn = true);
      });
    });
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mounted) widget.onDone();
    });
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() => _version = 'v${info.version} (${info.buildNumber})');
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPrimary, // same cyan as the native splash
      body: Stack(
        children: [
          // Logo centered — matches the native splash exactly.
          Center(
            child: Image.asset('assets/icon/splash_logo.png',
                width: 120, height: 120),
          ),
          // Version + developer credit, fading in at the bottom.
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: Spacing.xl4),
              child: AnimatedOpacity(
                opacity: _fadeIn ? 1 : 0,
                duration: const Duration(milliseconds: 500),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('SBA',
                        style: AppType.sh2.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5)),
                    const SizedBox(height: Spacing.xs),
                    Text(_version,
                        style: AppType.caption
                            .copyWith(color: Colors.white70)),
                    const SizedBox(height: Spacing.sm),
                    Text('Designed & built by Kalisa Ngabo Kevin',
                        style: AppType.caption
                            .copyWith(color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
