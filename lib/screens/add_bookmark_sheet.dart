// Quick-add bottom sheet: clipboard auto-detect, live preview, reminder picker.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../design/tokens.dart';
import '../models/bookmark.dart';
import '../providers/bookmark_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/date_helpers.dart';
import '../utils/fetch_web_metadata.dart';
import '../utils/reminder_picker.dart';
import '../utils/collection_picker.dart';

Future<void> showAddBookmarkSheet(BuildContext context, {String? initialText}) {
  final colors = context.read<ThemeProvider>().colors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
    ),
    builder: (_) => _AddBookmarkSheet(initialText: initialText),
  );
}

class _AddBookmarkSheet extends StatefulWidget {
  final String? initialText;
  const _AddBookmarkSheet({this.initialText});

  @override
  State<_AddBookmarkSheet> createState() => _AddBookmarkSheetState();
}

class _AddBookmarkSheetState extends State<_AddBookmarkSheet> {
  final _controller = TextEditingController();
  BookmarkCategory? _preview;
  DateTime? _remindAt;
  String? _collection;
  bool _saving = false;
  bool _loading = false;
  Timer? _debounce;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    final shared = widget.initialText?.trim();
    if (shared != null && shared.isNotEmpty) {
      _controller.text = shared;
      _onChanged(shared);
    } else {
      _prefillFromClipboard();
    }
  }

  Future<void> _prefillFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty && isValidUrl(text) && _controller.text.isEmpty) {
      _controller.text = text;
      _onChanged(text);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final text = value.trim();
    _debounce?.cancel();
    if (text.isEmpty) {
      setState(() {
        _preview = null;
        _loading = false;
      });
      return;
    }
    if (!isValidUrl(text)) {
      setState(() {
        _preview = TextCategory(content: text);
        _loading = false;
      });
      return;
    }
    setState(() {
      _preview = UrlCategory(url: text);
      _loading = true;
    });
    final seq = ++_seq;
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final meta = await fetchWebMetadata(text);
      if (!mounted || seq != _seq) return;
      setState(() {
        _loading = false;
        _preview = meta.title != null
            ? WebPageCategory(
                title: meta.title!,
                url: text,
                imageUrl: meta.imageUrl,
                description: meta.description)
            : UrlCategory(url: text);
      });
    });
  }

  Future<void> _save() async {
    final preview = _preview;
    if (preview == null) return;
    setState(() => _saving = true);
    await context.read<BookmarkProvider>().addBookmark(
          Bookmark(
            id: const Uuid().v4(),
            date: DateTime.now().toIso8601String(),
            opened: false,
            category: preview,
            remindAt: _remindAt?.toIso8601String(),
            collection: _collection,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<ThemeProvider>().colors;
    final canSave = _preview != null && !_saving && !_loading;

    return Padding(
      padding: EdgeInsets.only(
        left: Spacing.lg,
        right: Spacing.lg,
        top: Spacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + Spacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: Spacing.md),
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(Radii.full),
              ),
            ),
          ),
          Text('New bookmark',
              style: AppType.sh1.copyWith(color: colors.text)),
          const SizedBox(height: Spacing.md),
          // Input
          Container(
            padding: const EdgeInsets.all(Spacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceSecondary,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: colors.border, width: 1.5),
            ),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              autofocus: true,
              maxLines: 4,
              minLines: 2,
              cursorColor: colors.accent,
              style: AppType.body.copyWith(color: colors.text),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'Paste a link or type a note…',
                hintStyle: TextStyle(color: colors.textSecondary),
              ),
            ),
          ),
          if (_preview != null) ...[
            const SizedBox(height: Spacing.md),
            _PreviewCard(preview: _preview!, loading: _loading, colors: colors),
          ],
          const SizedBox(height: Spacing.md),
          // Reminder row
          _ReminderRow(
            remindAt: _remindAt,
            colors: colors,
            onPick: () async {
              final picked = await pickReminder(context);
              if (picked != null) setState(() => _remindAt = picked);
            },
            onClear: () => setState(() => _remindAt = null),
          ),
          const SizedBox(height: Spacing.sm),
          // Collection row
          _OptionRow(
            colors: colors,
            icon: Icons.folder_outlined,
            set: _collection != null,
            label: _collection ?? 'Add to a collection',
            onTap: () async {
              final res = await pickCollection(context, current: _collection);
              if (res != null) {
                setState(() => _collection = res.isEmpty ? null : res);
              }
            },
            onClear: () => setState(() => _collection = null),
          ),
          const SizedBox(height: Spacing.lg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canSave ? _save : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                disabledBackgroundColor: colors.accent.withValues(alpha: 0.4),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.md)),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text('Save bookmark',
                      style:
                          AppType.bodyMedium.copyWith(color: colors.textOnAccent)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final DateTime? remindAt;
  final AppColors colors;
  final VoidCallback onPick;
  final VoidCallback onClear;
  const _ReminderRow({
    required this.remindAt,
    required this.colors,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final set = remindAt != null;
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(Radii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.md),
        decoration: BoxDecoration(
          color: set ? colors.accentLight : colors.surfaceSecondary,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(
              color: set ? colors.accent : colors.border, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(Icons.notifications_active,
                size: 20, color: set ? colors.accent : colors.textSecondary),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Text(
                set
                    ? formatReminderDate(remindAt!.toIso8601String())
                    : 'Add a reminder',
                style: AppType.bodyMedium.copyWith(
                    color: set ? colors.accent : colors.text),
              ),
            ),
            if (set)
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close, size: 18, color: colors.textSecondary),
              )
            else
              Icon(Icons.chevron_right, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  final AppColors colors;
  final IconData icon;
  final bool set;
  final String label;
  final VoidCallback onTap;
  final VoidCallback onClear;
  const _OptionRow({
    required this.colors,
    required this.icon,
    required this.set,
    required this.label,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.md),
        decoration: BoxDecoration(
          color: set ? colors.accentLight : colors.surfaceSecondary,
          borderRadius: BorderRadius.circular(Radii.md),
          border:
              Border.all(color: set ? colors.accent : colors.border, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 20, color: set ? colors.accent : colors.textSecondary),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.bodyMedium
                      .copyWith(color: set ? colors.accent : colors.text)),
            ),
            if (set)
              GestureDetector(
                onTap: onClear,
                child:
                    Icon(Icons.close, size: 18, color: colors.textSecondary),
              )
            else
              Icon(Icons.chevron_right, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final BookmarkCategory preview;
  final bool loading;
  final AppColors colors;
  const _PreviewCard(
      {required this.preview, required this.loading, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: colors.border),
      ),
      child: switch (preview) {
        TextCategory(:final content) => Text(content,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppType.body.copyWith(color: colors.text)),
        UrlCategory(:final url) => Row(
            children: [
              if (loading)
                SizedBox(
                    height: 14,
                    width: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: colors.accent))
              else
                Icon(Icons.link, size: 16, color: colors.accent),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: Text(loading ? 'Fetching preview…' : url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.caption.copyWith(color: colors.accent)),
              ),
            ],
          ),
        WebPageCategory(:final title, :final url, :final imageUrl) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl != null && imageUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.sm),
                  child: Image.network(imageUrl,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.public, color: colors.accent)),
                ),
                const SizedBox(width: Spacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppType.bodyMedium.copyWith(color: colors.text)),
                    const SizedBox(height: 2),
                    Text(url,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppType.caption.copyWith(color: colors.accent)),
                  ],
                ),
              ),
            ],
          ),
      },
    );
  }
}
