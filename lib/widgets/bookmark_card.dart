// Bookmark card — leading icon/thumbnail, title, collection + reminder pills.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../design/tokens.dart';
import '../models/bookmark.dart';
import '../providers/theme_provider.dart';
import '../utils/date_helpers.dart';

class BookmarkCard extends StatelessWidget {
  final Bookmark bookmark;
  final VoidCallback onPress;
  final VoidCallback? onLongPress;
  final VoidCallback? onMenu;

  const BookmarkCard({
    super.key,
    required this.bookmark,
    required this.onPress,
    this.onLongPress,
    this.onMenu,
  });

  ({IconData icon, String label}) get _meta => switch (bookmark.category) {
    TextCategory() => (icon: Icons.format_quote, label: 'NOTE'),
    UrlCategory() => (icon: Icons.link, label: 'LINK'),
    WebPageCategory() => (icon: Icons.public, label: 'SITE'),
  };

  String get _title => switch (bookmark.category) {
    TextCategory(:final content) => content,
    UrlCategory(:final title, :final url) => title ?? url,
    WebPageCategory(:final title) => title,
  };

  String? get _subtitle => switch (bookmark.category) {
    TextCategory() => null,
    UrlCategory(:final url) => url,
    WebPageCategory(:final url) => url,
  };

  String? get _thumb => switch (bookmark.category) {
    WebPageCategory(:final imageUrl) => imageUrl,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<ThemeProvider>().colors;
    final dim = bookmark.opened ? 0.55 : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.lg,
        vertical: Spacing.sm,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPress,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(Radii.lg),
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(color: colors.border, width: 1.5),
              boxShadow: AppShadows.sm,
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Leading(thumb: _thumb, icon: _meta.icon, colors: colors),
                      const SizedBox(width: Spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Opacity(
                              opacity: dim,
                              child: Text(
                                _title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppType.bodyMedium.copyWith(
                                  color: colors.text,
                                ),
                              ),
                            ),
                            if (_subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                _subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppType.caption.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (onMenu != null)
                        GestureDetector(
                          onTap: onMenu,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: Spacing.xs,
                              bottom: Spacing.sm,
                            ),
                            child: Icon(
                              Icons.more_vert,
                              size: 20,
                              color: colors.textTertiary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  Row(
                    children: [
                      Text(
                        _meta.label,
                        style: AppType.label.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                      const SizedBox(width: Spacing.sm),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: colors.textTertiary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: Spacing.sm),
                      Text(
                        formatDate(bookmark.date),
                        style: AppType.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      if (bookmark.collection != null) ...[
                        const SizedBox(width: Spacing.sm),
                        Flexible(
                          child: _CollectionChip(
                            name: bookmark.collection!,
                            colors: colors,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (bookmark.remindAt != null)
                        _ReminderPill(iso: bookmark.remindAt!, colors: colors),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Leading extends StatelessWidget {
  final String? thumb;
  final IconData icon;
  final AppColors colors;
  const _Leading({
    required this.thumb,
    required this.icon,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: colors.accentLight,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Icon(icon, size: 22, color: colors.accent),
    );
    if (thumb == null || thumb!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: Image.network(
        thumb!,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _CollectionChip extends StatelessWidget {
  final String name;
  final AppColors colors;
  const _CollectionChip({required this.name, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.folder, size: 12, color: colors.textTertiary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.captionMedium.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _ReminderPill extends StatelessWidget {
  final String iso;
  final AppColors colors;
  const _ReminderPill({required this.iso, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: colors.accentLight,
        borderRadius: BorderRadius.circular(Radii.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_active, size: 12, color: colors.accent),
          const SizedBox(width: 4),
          Text(
            reminderLabel(iso),
            style: AppType.captionMedium.copyWith(color: colors.accent),
          ),
        ],
      ),
    );
  }
}
