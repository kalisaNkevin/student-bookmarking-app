// Ported from src/utils/dateHelpers.ts
import 'package:intl/intl.dart';

String formatDate(String isoString) {
  final date = DateTime.parse(isoString);
  final now = DateTime.now();
  final diffDays = DateTime(now.year, now.month, now.day)
      .difference(DateTime(date.year, date.month, date.day))
      .inDays;

  if (diffDays == 0) return 'Today';
  if (diffDays == 1) return 'Yesterday';
  if (diffDays < 7) return '$diffDays days ago';

  return DateFormat('MMM d, y').format(date);
}

String formatReminderDate(String isoString) {
  final date = DateTime.parse(isoString);
  return DateFormat('EEE, MMM d, h:mm a').format(date);
}

/// Compact reminder label for pills, e.g. "in 3h", "Tomorrow 9:00 AM", "Past".
String reminderLabel(String isoString) {
  final date = DateTime.parse(isoString);
  final now = DateTime.now();
  final diff = date.difference(now);

  if (diff.isNegative) return 'Past';
  if (diff.inMinutes < 60) return 'in ${diff.inMinutes}m';
  if (diff.inHours < 24 && date.day == now.day) {
    return DateFormat('h:mm a').format(date);
  }
  if (diff.inHours < 48) return 'Tmrw ${DateFormat('h:mm a').format(date)}';
  if (diff.inDays < 7) return DateFormat('EEE h:mm a').format(date);
  return DateFormat('MMM d').format(date);
}

bool isValidUrl(String text) {
  final uri = Uri.tryParse(text);
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}
