// Ported from src/storage/bookmarkStorage.ts
// AsyncStorage -> shared_preferences. Supabase sync mirrors the RN row mapping.
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase.dart';
import '../models/bookmark.dart';

const _storageKey = '@lynk/bookmarks';

Future<List<Bookmark>> loadBookmarks() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Bookmark.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
}

Future<void> _persist(List<Bookmark> bookmarks) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    _storageKey,
    jsonEncode(bookmarks.map((b) => b.toJson()).toList()),
  );
}

Future<void> saveBookmark(Bookmark bookmark) async {
  final existing = await loadBookmarks();
  await _persist([bookmark, ...existing]);
}

/// Replace the entire local cache — used after a remote sync/merge so pulled
/// bookmarks are written to disk, not just held in memory.
Future<void> saveAll(List<Bookmark> bookmarks) => _persist(bookmarks);

Future<void> deleteBookmark(String id) async {
  final existing = await loadBookmarks();
  await _persist(existing.where((b) => b.id != id).toList());
}

Future<void> updateBookmark(Bookmark updated) async {
  final existing = await loadBookmarks();
  await _persist(
    existing.map((b) => b.id == updated.id ? updated : b).toList(),
  );
}

// ── Collection names (persisted independently so empty collections survive) ──

const _collectionsKey = '@lynk/collections';

Future<List<String>> loadCollectionNames() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList(_collectionsKey) ?? [];
}

Future<void> saveCollectionNames(List<String> names) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_collectionsKey, names);
}

Future<void> clearAll() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_storageKey);
}

// ── Supabase sync ──────────────────────────────────────────────────────────
// Mirrors toRow / fromRow / syncToSupabase / deleteFromSupabase /
// fetchRemoteBookmarks in bookmarkStorage.ts.

Map<String, dynamic> _toRow(Bookmark b) {
  final cat = b.category;
  final textContent = switch (cat) {
    TextCategory() => cat.content,
    UrlCategory() => cat.title,
    WebPageCategory() => cat.title,
  };
  final urlContent = switch (cat) {
    TextCategory() => null,
    UrlCategory() => cat.url,
    WebPageCategory() => cat.url,
  };
  return {
    'id': b.id,
    'user_id': b.userId,
    'date': b.date,
    'opened': b.opened,
    'type': cat.type,
    'text_content': textContent,
    'url_content': urlContent,
    'image_url': cat is WebPageCategory ? cat.imageUrl : null,
    'description': cat is WebPageCategory ? cat.description : null,
    'remind_at': b.remindAt,
    'collection': b.collection,
    'updated_at': DateTime.now().toIso8601String(),
  };
}

Bookmark _fromRow(Map<String, dynamic> row) {
  return Bookmark(
    id: row['id'] as String,
    date: row['date'] as String,
    opened: row['opened'] as bool? ?? false,
    category: BookmarkCategory.fromType(
      type: row['type'] as String,
      textContent: row['text_content'] as String?,
      urlContent: row['url_content'] as String?,
      imageUrl: row['image_url'] as String?,
      description: row['description'] as String?,
    ),
    remindAt: row['remind_at'] as String?,
    userId: row['user_id'] as String?,
    collection: row['collection'] as String?,
  );
}

Future<void> syncToSupabase(Bookmark bookmark) async {
  await supabase.from('bookmarks').upsert(_toRow(bookmark));
}

Future<void> deleteFromSupabase(String id) async {
  await supabase.from('bookmarks').delete().eq('id', id);
}

Future<void> deleteAllFromSupabase(String userId) async {
  await supabase.from('bookmarks').delete().eq('user_id', userId);
}

Future<List<Bookmark>> fetchRemoteBookmarks(String userId) async {
  try {
    final data = await supabase
        .from('bookmarks')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);
    return (data as List)
        .map((r) => _fromRow(r as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
}
