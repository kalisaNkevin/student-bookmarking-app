// Ported from src/context/BookmarkContext.tsx
// Context + useReducer -> ChangeNotifier. Local-first with Supabase sync.
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../services/supabase.dart';
import '../services/notification_service.dart';
import '../models/bookmark.dart';
import '../storage/bookmark_storage.dart' as storage;

class BookmarkProvider extends ChangeNotifier {
  List<Bookmark> _bookmarks = [];
  bool _loading = true;
  Session? _session;
  StreamSubscription<AuthState>? _authSub;
  // Persisted collection names so collections survive even when empty.
  Set<String> _collectionNames = {};

  List<Bookmark> get bookmarks => _bookmarks;
  bool get loading => _loading;
  Session? get session => _session;
  bool get isSignedIn => _session != null;

  BookmarkProvider() {
    _init();
  }

  Future<void> _init() async {
    // Load local first (offline-first).
    _loading = true;
    notifyListeners();
    _collectionNames = (await storage.loadCollectionNames()).toSet();
    final local = await storage.loadBookmarks();
    if (local.isEmpty) {
      _bookmarks = _seed();
      for (final b in _bookmarks.reversed) {
        await storage.saveBookmark(b);
      }
    } else {
      _bookmarks = local;
    }
    // Migrate collection names already used by bookmarks into the persisted set
    // so existing collections survive even after they're emptied.
    final used = _bookmarks
        .map((b) => b.collection)
        .whereType<String>()
        .where((c) => c.trim().isNotEmpty);
    if (used.any((c) => !_collectionNames.contains(c))) {
      _collectionNames.addAll(used);
      await storage.saveCollectionNames(_collectionNames.toList());
    }
    _loading = false;
    notifyListeners();

    // Wire up auth session + listener.
    _session = supabase.auth.currentSession;
    _authSub = supabase.auth.onAuthStateChange.listen((data) {
      _session = data.session;
      notifyListeners();
      if (_session != null) refreshFromRemote();
    });
    if (_session != null) refreshFromRemote();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> refreshFromRemote() async {
    final userId = _session?.user.id;
    if (userId == null) return;
    final remote = await storage.fetchRemoteBookmarks(userId);

    // Back up any local-only bookmarks (e.g. created before signing in, or on
    // another offline session) so signing in never silently drops them, then
    // merge remote truth with them by id.
    final remoteIds = remote.map((b) => b.id).toSet();
    final localOnly = _bookmarks
        .where((b) => !remoteIds.contains(b.id))
        .map((b) => b.copyWith(userId: userId))
        .toList();
    for (final b in localOnly) {
      await storage.syncToSupabase(b);
    }

    final merged = [...remote, ...localOnly];
    if (merged.isEmpty) return; // nothing anywhere — keep current state
    merged.sort((a, b) => b.date.compareTo(a.date)); // newest first (ISO dates)

    _bookmarks = merged;
    await storage.saveAll(merged); // persist, don't just hold in memory
    notifyListeners();
  }

  Future<void> addBookmark(Bookmark bookmark) async {
    final withUser = _session != null
        ? bookmark.copyWith(userId: _session!.user.id)
        : bookmark;
    _bookmarks = [withUser, ..._bookmarks];
    notifyListeners();
    await storage.saveBookmark(withUser);
    if (withUser.remindAt != null) {
      await NotificationService.schedule(
        bookmarkId: withUser.id,
        title: 'Bookmark reminder',
        body: withUser.label,
        when: DateTime.parse(withUser.remindAt!),
      );
    }
    if (_session != null) await storage.syncToSupabase(withUser);
  }

  Future<void> removeBookmark(String id) async {
    _bookmarks = _bookmarks.where((b) => b.id != id).toList();
    notifyListeners();
    await NotificationService.cancel(id);
    await storage.deleteBookmark(id);
    if (_session != null) await storage.deleteFromSupabase(id);
  }

  /// All collection names — persisted ones plus any used by bookmarks, sorted.
  List<String> get collections {
    final used = _bookmarks
        .map((b) => b.collection)
        .whereType<String>()
        .where((c) => c.trim().isNotEmpty);
    final all = {..._collectionNames, ...used}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return all;
  }

  /// Create an (initially empty) collection that persists until deleted.
  Future<void> createCollection(String name) async {
    final t = name.trim();
    if (t.isEmpty || _collectionNames.contains(t)) return;
    _collectionNames.add(t);
    notifyListeners();
    await storage.saveCollectionNames(_collectionNames.toList());
  }

  /// Delete a collection and clear it from any bookmarks that used it.
  Future<void> deleteCollection(String name) async {
    _collectionNames.remove(name);
    final affected = _bookmarks.where((b) => b.collection == name).toList();
    _bookmarks = _bookmarks
        .map(
          (b) => b.collection == name ? b.copyWith(clearCollection: true) : b,
        )
        .toList();
    notifyListeners();
    await storage.saveCollectionNames(_collectionNames.toList());
    for (final b in affected) {
      final updated = b.copyWith(clearCollection: true);
      await storage.updateBookmark(updated);
      if (_session != null) await storage.syncToSupabase(updated);
    }
  }

  /// Set or clear a bookmark's collection.
  Future<void> setCollection(String id, String? name) async {
    final idx = _bookmarks.indexWhere((b) => b.id == id);
    if (idx == -1) return;
    final trimmed = name?.trim();
    final updated = (trimmed == null || trimmed.isEmpty)
        ? _bookmarks[idx].copyWith(clearCollection: true)
        : _bookmarks[idx].copyWith(collection: trimmed);
    if (trimmed != null && trimmed.isNotEmpty) {
      _collectionNames.add(trimmed);
    }
    _bookmarks = [..._bookmarks]..[idx] = updated;
    notifyListeners();
    await storage.updateBookmark(updated);
    await storage.saveCollectionNames(_collectionNames.toList());
    if (_session != null) await storage.syncToSupabase(updated);
  }

  /// Set or clear a reminder on an existing bookmark.
  Future<void> setReminder(String id, DateTime? when) async {
    final idx = _bookmarks.indexWhere((b) => b.id == id);
    if (idx == -1) return;
    final updated = when == null
        ? _bookmarks[idx].copyWith(clearRemindAt: true)
        : _bookmarks[idx].copyWith(remindAt: when.toIso8601String());
    _bookmarks = [..._bookmarks]..[idx] = updated;
    notifyListeners();
    await storage.updateBookmark(updated);
    if (when == null) {
      await NotificationService.cancel(id);
    } else {
      await NotificationService.schedule(
        bookmarkId: id,
        title: 'Bookmark reminder',
        body: updated.label,
        when: when,
      );
    }
    if (_session != null) await storage.syncToSupabase(updated);
  }

  Future<void> deleteAllData({bool includeRemote = true}) async {
    final userId = _session?.user.id;
    // Cancel any scheduled reminders so they don't fire for deleted bookmarks.
    for (final b in _bookmarks) {
      await NotificationService.cancel(b.id);
    }
    _bookmarks = [];
    _collectionNames = {};
    notifyListeners();
    await storage.clearAll();
    await storage.saveCollectionNames([]);
    if (includeRemote && userId != null) {
      await storage.deleteAllFromSupabase(userId);
    }
  }

  Future<void> markOpened(String id) async {
    final idx = _bookmarks.indexWhere((b) => b.id == id);
    if (idx == -1 || _bookmarks[idx].opened) return;
    final updated = _bookmarks[idx].copyWith(opened: true);
    _bookmarks = [..._bookmarks]..[idx] = updated;
    notifyListeners();
    await storage.updateBookmark(updated);
    if (_session != null) await storage.syncToSupabase(updated);
  }

  // ── Auth (mirrors signIn / signUp / signOut) ───────────────────────────────

  /// Returns null on success, or an error message.
  Future<String?> signIn(String email, String password) async {
    try {
      await supabase.auth.signInWithPassword(email: email, password: password);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signUp(String email, String password) async {
    try {
      // emailRedirectTo makes the confirmation email reopen the app via the
      // sba:// deep link; supabase_flutter completes the session on return.
      await supabase.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: kAuthRedirect,
      );
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  // Mirrors filteredBookmarks() in BookmarkContext.tsx
  List<Bookmark> filteredBookmarks(
    SortFilter filter,
    String query, {
    String? collection,
  }) {
    var result = _bookmarks;

    if (collection != null) {
      result = result.where((b) => b.collection == collection).toList();
    }

    switch (filter) {
      case SortFilter.text:
        result = result.where((b) => b.category is TextCategory).toList();
        break;
      case SortFilter.websites:
        result = result
            .where(
              (b) => b.category is UrlCategory || b.category is WebPageCategory,
            )
            .toList();
        break;
      case SortFilter.scheduled:
        result = result.where((b) => b.remindAt != null).toList();
        break;
      case SortFilter.all:
        break;
    }

    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((b) {
        final cat = b.category;
        return switch (cat) {
          TextCategory() => cat.content.toLowerCase().contains(q),
          UrlCategory() =>
            cat.url.toLowerCase().contains(q) ||
                (cat.title?.toLowerCase().contains(q) ?? false),
          WebPageCategory() =>
            cat.title.toLowerCase().contains(q) ||
                cat.url.toLowerCase().contains(q),
        };
      }).toList();
    }

    return result;
  }

  List<Bookmark> _seed() {
    final now = DateTime.now();
    const uuid = Uuid();
    String iso(int daysAgo) =>
        now.subtract(Duration(days: daysAgo)).toIso8601String();
    return [
      Bookmark(
        id: uuid.v4(),
        date: iso(0),
        opened: false,
        category: const WebPageCategory(
          title: 'Flutter — Build apps for any screen',
          url: 'https://flutter.dev',
          imageUrl: 'https://flutter.dev/assets/favicon.png',
        ),
      ),
      Bookmark(
        id: uuid.v4(),
        date: iso(1),
        opened: false,
        category: const UrlCategory(
          url: 'https://supabase.com/docs',
          title: 'Supabase Docs',
        ),
      ),
      Bookmark(
        id: uuid.v4(),
        date: iso(3),
        opened: true,
        category: const TextCategory(
          content:
              'Remember: finish the Share Extension before shipping. Native target on iOS, intent filter on Android.',
        ),
        remindAt: now.add(const Duration(days: 2)).toIso8601String(),
      ),
    ];
  }
}
