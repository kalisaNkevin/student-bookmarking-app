// Lock gate shown when biometric lock is enabled and the app is locked.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../design/tokens.dart';
import '../providers/lock_provider.dart';
import '../providers/theme_provider.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    // Auto-prompt as soon as the lock screen appears.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LockProvider>().authenticate();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<ThemeProvider>().colors;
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
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock, size: 56, color: colors.accent),
              const SizedBox(height: Spacing.lg),
              Text('SBA is locked',
                  style: AppType.sh1.copyWith(color: colors.text)),
              const SizedBox(height: Spacing.sm),
              Text('Authenticate to view your bookmarks',
                  style: AppType.caption.copyWith(color: colors.textSecondary)),
              const SizedBox(height: Spacing.xl),
              ElevatedButton.icon(
                onPressed: () => context.read<LockProvider>().authenticate(),
                icon: Icon(Icons.fingerprint, color: colors.textOnAccent),
                label: Text('Unlock',
                    style:
                        AppType.bodyMedium.copyWith(color: colors.textOnAccent)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.xl, vertical: Spacing.md),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
