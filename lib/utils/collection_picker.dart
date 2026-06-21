// Collection picker — choose an existing collection, create a new one, or none.
// Returns: null = cancelled, '' = no collection, otherwise the collection name.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../design/tokens.dart';
import '../providers/bookmark_provider.dart';
import '../providers/theme_provider.dart';

Future<String?> pickCollection(BuildContext context, {String? current}) {
  final colors = context.read<ThemeProvider>().colors;
  final provider = context.read<BookmarkProvider>();
  final existing = provider.collections;

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: colors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.folder_outlined, color: colors.accent, size: 20),
                const SizedBox(width: Spacing.sm),
                Text('Collection',
                    style: AppType.sh2.copyWith(color: colors.text)),
              ],
            ),
            const SizedBox(height: Spacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.block, color: colors.textSecondary),
              title: Text('No collection',
                  style: AppType.bodyMedium.copyWith(color: colors.text)),
              trailing: current == null
                  ? Icon(Icons.check, color: colors.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, ''),
            ),
            for (final name in existing)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.folder, color: colors.accent),
                title: Text(name,
                    style: AppType.bodyMedium.copyWith(color: colors.text)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (current == name)
                      Icon(Icons.check, color: colors.accent),
                    IconButton(
                      icon: Icon(Icons.delete_outline,
                          size: 20, color: colors.textTertiary),
                      tooltip: 'Delete collection',
                      onPressed: () async {
                        final ok = await _confirmDelete(ctx, colors, name);
                        if (ok && ctx.mounted) {
                          provider.deleteCollection(name);
                          Navigator.pop(ctx);
                        }
                      },
                    ),
                  ],
                ),
                onTap: () => Navigator.pop(ctx, name),
              ),
            const Divider(height: Spacing.lg),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.add, color: colors.accent),
              title: Text('New collection…',
                  style: AppType.bodyMedium.copyWith(color: colors.accent)),
              onTap: () async {
                final name = await _promptNewName(ctx, colors);
                if (name != null && name.trim().isNotEmpty && ctx.mounted) {
                  // Persist the collection now so it survives even if empty.
                  await provider.createCollection(name.trim());
                  if (ctx.mounted) Navigator.pop(ctx, name.trim());
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool> _confirmDelete(
    BuildContext context, AppColors colors, String name) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: colors.surface,
      title: Text('Delete "$name"?', style: TextStyle(color: colors.text)),
      content: Text(
        'The collection is removed. Bookmarks in it are kept, just uncategorized.',
        style: TextStyle(color: colors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Cancel', style: TextStyle(color: colors.textSecondary)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text('Delete', style: TextStyle(color: colors.danger)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<String?> _promptNewName(BuildContext context, AppColors colors) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: colors.surface,
      title: Text('New collection', style: TextStyle(color: colors.text)),
      content: TextField(
        controller: controller,
        autofocus: true,
        cursorColor: colors.accent,
        style: TextStyle(color: colors.text),
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          hintText: 'e.g. Recipes, Job hunt, Databases',
          hintStyle: TextStyle(color: colors.textSecondary),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: colors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: colors.accent),
          ),
        ),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('Cancel',
              style: TextStyle(color: colors.textSecondary)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: Text('Create', style: TextStyle(color: colors.accent)),
        ),
      ],
    ),
  );
}
