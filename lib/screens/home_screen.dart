// Home — search, filters, bookmark list with skeleton loading + quick actions.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../design/tokens.dart';
import '../models/bookmark.dart';
import '../providers/bookmark_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/bookmark_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/search_bar.dart';
import '../widgets/skeleton.dart';
import '../utils/reminder_picker.dart';
import '../utils/collection_picker.dart';
import 'add_bookmark_sheet.dart';
import 'auth_screen.dart';
import 'settings_screen.dart';

const _filters = [
  (SortFilter.all, 'All', Icons.bookmark),
  (SortFilter.text, 'Notes', Icons.format_quote),
  (SortFilter.websites, 'Links', Icons.link),
  (SortFilter.scheduled, 'Reminders', Icons.notifications),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SortFilter _filter = SortFilter.all;
  String _query = '';
  String? _collectionFilter;

  void _handlePress(Bookmark b) {
    context.read<BookmarkProvider>().markOpened(b.id);
    final cat = b.category;
    final url = switch (cat) {
      UrlCategory() => cat.url,
      WebPageCategory() => cat.url,
      _ => null,
    };
    if (url != null) {
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  // Text used for Copy / Share: the URL for links & sites (with title when we
  // have one), or the note's content for text bookmarks.
  String _shareText(Bookmark b) => switch (b.category) {
    TextCategory(:final content) => content,
    UrlCategory(:final url, :final title) =>
      title == null || title.isEmpty ? url : '$title\n$url',
    WebPageCategory(:final url, :final title) =>
      title.isEmpty ? url : '$title\n$url',
  };

  void _showActions(Bookmark b) {
    final colors = context.read<ThemeProvider>().colors;
    final provider = context.read<BookmarkProvider>();
    final hasReminder = b.remindAt != null;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: Spacing.sm),
            _action(
              sheetCtx,
              colors,
              Icons.notifications_active,
              hasReminder ? 'Change reminder' : 'Set reminder',
              () async {
                Navigator.pop(sheetCtx);
                final when = await pickReminder(context);
                if (when != null) await provider.setReminder(b.id, when);
              },
            ),
            if (hasReminder)
              _action(
                sheetCtx,
                colors,
                Icons.notifications_off,
                'Remove reminder',
                () {
                  Navigator.pop(sheetCtx);
                  provider.setReminder(b.id, null);
                },
              ),
            _action(
              sheetCtx,
              colors,
              Icons.folder_outlined,
              b.collection == null ? 'Add to collection' : 'Move collection',
              () async {
                Navigator.pop(sheetCtx);
                final res = await pickCollection(
                  context,
                  current: b.collection,
                );
                if (res != null) {
                  await provider.setCollection(b.id, res.isEmpty ? null : res);
                }
              },
            ),
            if (b.collection != null)
              _action(
                sheetCtx,
                colors,
                Icons.folder_off,
                'Remove from collection',
                () {
                  Navigator.pop(sheetCtx);
                  provider.setCollection(b.id, null);
                },
              ),
            _action(sheetCtx, colors, Icons.copy_outlined, 'Copy', () {
              Navigator.pop(sheetCtx);
              Clipboard.setData(ClipboardData(text: _shareText(b)));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
            }),
            _action(sheetCtx, colors, Icons.ios_share, 'Share', () {
              Navigator.pop(sheetCtx);
              SharePlus.instance.share(ShareParams(text: _shareText(b)));
            }),
            _action(sheetCtx, colors, Icons.delete_outline, 'Delete', () {
              Navigator.pop(sheetCtx);
              _deleteWithUndo(b);
            }, danger: true),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
  }

  Widget _action(
    BuildContext ctx,
    AppColors colors,
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    final color = danger ? colors.danger : colors.text;
    return ListTile(
      leading: Icon(icon, color: danger ? colors.danger : colors.accent),
      title: Text(label, style: AppType.bodyMedium.copyWith(color: color)),
      onTap: onTap,
    );
  }

  void _deleteWithUndo(Bookmark b) {
    final provider = context.read<BookmarkProvider>();
    provider.removeBookmark(b.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Bookmark deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => provider.addBookmark(b),
          ),
        ),
      );
  }

  Widget _swipeDeleteBg(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.lg,
        vertical: Spacing.sm,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(
            0xFF334155,
          ), // slate panel, readable in both themes
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Spacing.xl),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.delete_outline, color: Colors.white, size: 22),
            SizedBox(width: 6),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleAccount(BookmarkProvider provider) {
    final colors = context.read<ThemeProvider>().colors;
    if (!provider.isSignedIn) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AuthScreen()));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text('Account', style: TextStyle(color: colors.text)),
        content: Text(
          'Signed in as ${provider.session?.user.email ?? 'unknown'}.\nYour bookmarks sync to the cloud.',
          style: TextStyle(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Close', style: TextStyle(color: colors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              provider.signOut();
              Navigator.pop(ctx);
            },
            child: Text('Sign out', style: TextStyle(color: colors.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final colors = theme.colors;
    final provider = context.watch<BookmarkProvider>();
    // Drop a collection filter that no longer exists (e.g. last item moved out).
    if (_collectionFilter != null &&
        !provider.collections.contains(_collectionFilter)) {
      _collectionFilter = null;
    }
    final bookmarks = provider.filteredBookmarks(
      _filter,
      _query,
      collection: _collectionFilter,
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
        floatingActionButton: FloatingActionButton(
          backgroundColor: colors.accent,
          foregroundColor: colors.textOnAccent,
          elevation: 2,
          onPressed: () => showAddBookmarkSheet(context),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: _bottomBar(colors),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: colors.accent,
            backgroundColor: colors.surface,
            onRefresh: () =>
                context.read<BookmarkProvider>().refreshFromRemote(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _header(theme, provider)),
                if (provider.loading)
                  const SliverToBoxAdapter(child: BookmarkListSkeleton())
                else if (bookmarks.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(filter: _filter),
                  )
                else
                  SliverList.builder(
                    itemCount: bookmarks.length,
                    itemBuilder: (_, i) {
                      final b = bookmarks[i];
                      return Dismissible(
                        key: ValueKey(b.id),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _deleteWithUndo(b),
                        background: _swipeDeleteBg(colors),
                        child: BookmarkCard(
                          bookmark: b,
                          onPress: () => _handlePress(b),
                          onLongPress: () => _showActions(b),
                          onMenu: () => _showActions(b),
                        ),
                      );
                    },
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeProvider theme, BookmarkProvider provider) {
    final colors = theme.colors;
    final count = provider.bookmarks.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SBA',
                      style: AppType.h2.copyWith(
                        color: colors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      provider.isSignedIn
                          ? '$count saved · synced'
                          : '$count saved · local only',
                      style: AppType.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _HeaderButton(
                icon: provider.isSignedIn ? Icons.cloud_done : Icons.cloud_off,
                onTap: () => _handleAccount(provider),
                colors: colors,
              ),
              const SizedBox(width: Spacing.sm),
              _HeaderButton(
                icon: Icons.settings,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
                colors: colors,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.sm,
            Spacing.lg,
            Spacing.sm,
          ),
          child: BookmarkSearchBar(
            value: _query,
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        // Collection filter — slim chips, only when collections exist.
        if (provider.collections.isNotEmpty)
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                Spacing.lg,
                0,
                Spacing.lg,
                Spacing.xs,
              ),
              children: [
                _collectionChip(colors, null, 'All'),
                for (final name in provider.collections) ...[
                  const SizedBox(width: Spacing.xs),
                  _collectionChip(colors, name, name),
                ],
              ],
            ),
          ),
        // Show the active filter as a quiet section label.
        if (_filter != SortFilter.all)
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, 0),
            child: Row(
              children: [
                Text(
                  _filterLabel(_filter).toUpperCase(),
                  style: AppType.label.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: Spacing.xs),
      ],
    );
  }

  String _filterLabel(SortFilter f) => _filters.firstWhere((e) => e.$1 == f).$2;

  Widget _collectionChip(AppColors colors, String? name, String label) {
    final selected = _collectionFilter == name;
    return GestureDetector(
      onTap: () => setState(() => _collectionFilter = name),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.full),
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            if (name != null) ...[
              Icon(
                Icons.folder,
                size: 13,
                color: selected ? colors.textOnAccent : colors.accent,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: AppType.captionMedium.copyWith(
                color: selected ? colors.textOnAccent : colors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (final (key, label, icon) in _filters)
                Expanded(child: _navItem(colors, key, label, icon)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    AppColors colors,
    SortFilter key,
    String label,
    IconData icon,
  ) {
    final selected = _filter == key;
    final color = selected ? colors.accent : colors.textTertiary;
    return InkWell(
      onTap: () => setState(() => _filter = key),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            label,
            style: AppType.label.copyWith(
              color: color,
              letterSpacing: 0,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final AppColors colors;
  const _HeaderButton({
    required this.icon,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: colors.border, width: 1.5),
        ),
        child: Icon(icon, size: 17, color: colors.accent),
      ),
    );
  }
}
