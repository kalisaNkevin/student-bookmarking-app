// Ported from src/screens/SettingsScreen.tsx — account, appearance, data, about.
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../design/tokens.dart';
import '../providers/bookmark_provider.dart';
import '../providers/lock_provider.dart';
import '../providers/theme_provider.dart';
import 'auth_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final colors = theme.colors;
    final provider = context.watch<BookmarkProvider>();
    final lock = context.watch<LockProvider>();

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
          foregroundColor: colors.text,
          title: Text('Settings', style: AppType.sh2.copyWith(color: colors.text)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(Spacing.lg),
            children: [
              // ── Account ──
              _Section(title: 'ACCOUNT', colors: colors, children: [
                if (provider.isSignedIn) ...[
                  _Tile(
                    colors: colors,
                    icon: Icons.cloud_done,
                    title: provider.session?.user.email ?? 'Signed in',
                    subtitle: 'Bookmarks sync to the cloud',
                  ),
                  _Tile(
                    colors: colors,
                    icon: Icons.logout,
                    title: 'Sign out',
                    danger: true,
                    onTap: () => provider.signOut(),
                  ),
                ] else
                  _Tile(
                    colors: colors,
                    icon: Icons.cloud_off,
                    title: 'Sign in to sync',
                    subtitle: 'Back up and sync across devices',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                    ),
                  ),
              ]),

              const SizedBox(height: Spacing.lg),

              // ── Appearance ──
              _Section(title: 'APPEARANCE', colors: colors, children: [
                for (final m in AppThemeMode.values)
                  _Tile(
                    colors: colors,
                    icon: switch (m) {
                      AppThemeMode.system => Icons.brightness_auto,
                      AppThemeMode.light => Icons.light_mode,
                      AppThemeMode.dark => Icons.dark_mode,
                    },
                    title: switch (m) {
                      AppThemeMode.system => 'System',
                      AppThemeMode.light => 'Light',
                      AppThemeMode.dark => 'Dark',
                    },
                    trailing: theme.mode == m
                        ? Icon(Icons.check, color: colors.accent)
                        : null,
                    onTap: () => theme.setMode(m),
                  ),
              ]),

              const SizedBox(height: Spacing.lg),

              // ── Security ──
              _Section(title: 'SECURITY', colors: colors, children: [
                _Tile(
                  colors: colors,
                  icon: Icons.fingerprint,
                  title: 'App lock',
                  subtitle: 'Require Face ID / fingerprint to open',
                  trailing: Switch(
                    value: lock.enabled,
                    activeThumbColor: colors.accent,
                    onChanged: (v) async {
                      final ok = await lock.setEnabled(v);
                      if (!ok && v && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Could not enable — no biometrics enrolled or authentication failed.'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ]),

              const SizedBox(height: Spacing.lg),

              // ── Data ──
              _Section(title: 'DATA', colors: colors, children: [
                _Tile(
                  colors: colors,
                  icon: Icons.delete_outline,
                  title: 'Delete all bookmarks',
                  danger: true,
                  onTap: () => _confirmDeleteAll(context, provider, colors),
                ),
              ]),

              const SizedBox(height: Spacing.xl),
              Center(
                child: Column(
                  children: [
                    FutureBuilder<PackageInfo>(
                      future: PackageInfo.fromPlatform(),
                      builder: (context, snap) {
                        final v = snap.hasData
                            ? 'v${snap.data!.version} (${snap.data!.buildNumber})'
                            : '';
                        return Text('SBA · $v',
                            style: AppType.caption
                                .copyWith(color: colors.textTertiary));
                      },
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text('Designed & built by Kalisa Ngabo Kevin',
                        style: AppType.caption
                            .copyWith(color: colors.textTertiary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAll(
      BuildContext context, BookmarkProvider provider, AppColors colors) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text('Delete all bookmarks?',
            style: TextStyle(color: colors.text)),
        content: Text(
          provider.isSignedIn
              ? 'This removes every bookmark from this device and the cloud. This cannot be undone.'
              : 'This removes every bookmark from this device. This cannot be undone.',
          style: TextStyle(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('Cancel', style: TextStyle(color: colors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              provider.deleteAllData();
              Navigator.pop(ctx);
            },
            child: Text('Delete all', style: TextStyle(color: colors.danger)),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final AppColors colors;
  const _Section(
      {required this.title, required this.children, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: Spacing.sm),
          child: Text(title,
              style: AppType.label.copyWith(
                  color: colors.textSecondary, letterSpacing: 1)),
        ),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: colors.border, width: 1.5),
            boxShadow: AppShadows.sm,
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final AppColors colors;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  const _Tile({
    required this.colors,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = danger ? colors.danger : colors.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.md),
          child: Row(
            children: [
              Icon(icon, size: 20, color: danger ? colors.danger : colors.accent),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppType.bodyMedium.copyWith(color: fg)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!,
                          style: AppType.caption
                              .copyWith(color: colors.textSecondary)),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
