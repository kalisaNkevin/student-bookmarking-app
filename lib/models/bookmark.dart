// Ported from src/models/Bookmark.ts
// TypeScript discriminated union -> Dart sealed class hierarchy.

enum SortFilter { all, text, websites, scheduled }

/// Mirrors BookmarkCategory: a sealed union of text | url | webPage.
sealed class BookmarkCategory {
  const BookmarkCategory();

  String get type;

  Map<String, dynamic> toJson();

  factory BookmarkCategory.fromType({
    required String type,
    String? textContent,
    String? urlContent,
    String? imageUrl,
    String? description,
  }) {
    switch (type) {
      case 'text':
        return TextCategory(content: textContent ?? '');
      case 'webPage':
        return WebPageCategory(
          title: textContent ?? '',
          url: urlContent ?? '',
          imageUrl: imageUrl,
          description: description,
        );
      case 'url':
      default:
        return UrlCategory(url: urlContent ?? '', title: textContent);
    }
  }
}

class TextCategory extends BookmarkCategory {
  final String content;
  const TextCategory({required this.content});

  @override
  String get type => 'text';

  @override
  Map<String, dynamic> toJson() => {'type': type, 'content': content};
}

class UrlCategory extends BookmarkCategory {
  final String url;
  final String? title;
  const UrlCategory({required this.url, this.title});

  @override
  String get type => 'url';

  @override
  Map<String, dynamic> toJson() =>
      {'type': type, 'url': url, if (title != null) 'title': title};
}

class WebPageCategory extends BookmarkCategory {
  final String title;
  final String url;
  final String? imageUrl;
  final String? description;
  const WebPageCategory({
    required this.title,
    required this.url,
    this.imageUrl,
    this.description,
  });

  @override
  String get type => 'webPage';

  @override
  Map<String, dynamic> toJson() => {
        'type': type,
        'title': title,
        'url': url,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (description != null) 'description': description,
      };
}

BookmarkCategory _categoryFromJson(Map<String, dynamic> json) {
  switch (json['type'] as String) {
    case 'text':
      return TextCategory(content: json['content'] as String? ?? '');
    case 'webPage':
      return WebPageCategory(
        title: json['title'] as String? ?? '',
        url: json['url'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        description: json['description'] as String?,
      );
    case 'url':
    default:
      return UrlCategory(
        url: json['url'] as String? ?? '',
        title: json['title'] as String?,
      );
  }
}

class Bookmark {
  final String id;
  final String date; // ISO 8601
  final bool opened;
  final BookmarkCategory category;
  final String? remindAt; // ISO 8601
  final String? userId; // Supabase user ID
  final String? collection; // optional collection name

  const Bookmark({
    required this.id,
    required this.date,
    required this.opened,
    required this.category,
    this.remindAt,
    this.userId,
    this.collection,
  });

  Bookmark copyWith({
    bool? opened,
    String? remindAt,
    String? userId,
    String? collection,
    bool clearRemindAt = false,
    bool clearCollection = false,
  }) {
    return Bookmark(
      id: id,
      date: date,
      opened: opened ?? this.opened,
      category: category,
      remindAt: clearRemindAt ? null : (remindAt ?? this.remindAt),
      userId: userId ?? this.userId,
      collection: clearCollection ? null : (collection ?? this.collection),
    );
  }

  /// Short label for the bookmark (used in reminder notifications).
  String get label => switch (category) {
        TextCategory(:final content) => content,
        UrlCategory(:final title, :final url) => title ?? url,
        WebPageCategory(:final title) => title,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'opened': opened,
        'category': category.toJson(),
        if (remindAt != null) 'remindAt': remindAt,
        if (userId != null) 'userId': userId,
        if (collection != null) 'collection': collection,
      };

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
        id: json['id'] as String,
        date: json['date'] as String,
        opened: json['opened'] as bool? ?? false,
        category:
            _categoryFromJson(json['category'] as Map<String, dynamic>),
        remindAt: json['remindAt'] as String?,
        userId: json['userId'] as String?,
        collection: json['collection'] as String?,
      );
}
