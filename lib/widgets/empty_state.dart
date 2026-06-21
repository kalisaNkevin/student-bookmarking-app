// Ported from src/components/EmptyState.tsx
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bookmark.dart';
import '../providers/theme_provider.dart';

const _messages = {
  SortFilter.all: (
    'No bookmarks yet',
    'Tap + to save a link or text snippet.'
  ),
  SortFilter.text: (
    'No text bookmarks',
    'Save a text snippet to see it here.'
  ),
  SortFilter.websites: (
    'No website bookmarks',
    'Save a URL to see it here.'
  ),
  SortFilter.scheduled: (
    'No reminders set',
    'Long-press a bookmark to set a reminder.'
  ),
};

class EmptyState extends StatelessWidget {
  final SortFilter filter;
  const EmptyState({super.key, this.filter = SortFilter.all});

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<ThemeProvider>().colors;
    final (title, subtitle) = _messages[filter] ?? _messages[SortFilter.all]!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: colors.text),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14, height: 20 / 14, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
