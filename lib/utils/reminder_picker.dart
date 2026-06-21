// Reminder picker — quick presets + custom date/time, returned as a DateTime.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../design/tokens.dart';
import '../providers/theme_provider.dart';
import '../services/notification_service.dart';

/// Shows a bottom sheet to pick a reminder time. Returns the chosen DateTime,
/// or null if the user cancels. Prompts for notification permission first.
Future<DateTime?> pickReminder(BuildContext context) async {
  await NotificationService.requestPermissions();
  if (!context.mounted) return null;
  final colors = context.read<ThemeProvider>().colors;
  final now = DateTime.now();

  final presets = <String, DateTime>{
    'In 1 hour': now.add(const Duration(hours: 1)),
    'In 3 hours': now.add(const Duration(hours: 3)),
    'Tonight 8 PM': DateTime(now.year, now.month, now.day, 20),
    'Tomorrow 9 AM':
        DateTime(now.year, now.month, now.day + 1, 9),
    'Next week': now.add(const Duration(days: 7)),
  };

  return showModalBottomSheet<DateTime>(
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
                Icon(Icons.notifications_active, color: colors.accent, size: 20),
                const SizedBox(width: Spacing.sm),
                Text('Remind me…',
                    style: AppType.sh2.copyWith(color: colors.text)),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: [
                for (final entry in presets.entries)
                  ActionChip(
                    label: Text(entry.key),
                    labelStyle: AppType.bodyMedium.copyWith(color: colors.text),
                    backgroundColor: colors.surfaceSecondary,
                    side: BorderSide(color: colors.border),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.md)),
                    onPressed: () => Navigator.pop(ctx, entry.value),
                  ),
              ],
            ),
            const SizedBox(height: Spacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(Icons.event, color: colors.accent),
                label: Text('Pick date & time',
                    style: AppType.bodyMedium.copyWith(color: colors.accent)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors.accent, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.md)),
                ),
                onPressed: () async {
                  final custom = await _pickCustom(ctx);
                  if (custom != null && ctx.mounted) {
                    Navigator.pop(ctx, custom);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<DateTime?> _pickCustom(BuildContext context) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    initialDate: now.add(const Duration(hours: 1)),
    firstDate: now,
    lastDate: now.add(const Duration(days: 365 * 5)),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
