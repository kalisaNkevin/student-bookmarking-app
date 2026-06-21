// Ported from src/utils/fetchWebMetadata.ts
// Regex-based HTML scraper for title, image/favicon, and description.
import 'dart:async';
import 'package:http/http.dart' as http;

class WebMetadata {
  final String? title;
  final String? imageUrl;
  final String? description;
  const WebMetadata({this.title, this.imageUrl, this.description});
}

const _htmlEntityMap = {
  '&amp;': '&',
  '&lt;': '<',
  '&gt;': '>',
  '&quot;': '"',
  '&#039;': "'",
  '&apos;': "'",
  '&nbsp;': ' ',
};

String _decodeHtmlEntities(String text) {
  return text.replaceAllMapped(
    RegExp(r'&[#\w]+;'),
    (m) => _htmlEntityMap[m[0]] ?? m[0]!,
  );
}

String? _extractMeta(String html, String name) {
  final patterns = [
    RegExp('<meta[^>]+name=["\']$name["\'][^>]+content=["\']([^"\']+)["\']',
        caseSensitive: false),
    RegExp('<meta[^>]+content=["\']([^"\']+)["\'][^>]+name=["\']$name["\']',
        caseSensitive: false),
    RegExp('<meta[^>]+property=["\']$name["\'][^>]+content=["\']([^"\']+)["\']',
        caseSensitive: false),
    RegExp('<meta[^>]+content=["\']([^"\']+)["\'][^>]+property=["\']$name["\']',
        caseSensitive: false),
  ];
  for (final re in patterns) {
    final match = re.firstMatch(html);
    final value = match?.group(1);
    if (value != null && value.isNotEmpty) {
      return _decodeHtmlEntities(value.trim());
    }
  }
  return null;
}

String? _extractTitle(String html) {
  final og = _extractMeta(html, 'og:title');
  if (og != null) return og;
  final tw = _extractMeta(html, 'twitter:title');
  if (tw != null) return tw;
  final match = RegExp(r'<title[^>]*>([^<]+)</title>', caseSensitive: false)
      .firstMatch(html);
  final t = match?.group(1);
  return (t != null && t.isNotEmpty) ? _decodeHtmlEntities(t.trim()) : null;
}

String? _extractFavicon(String html, String baseUrl) {
  final og = _extractMeta(html, 'og:image');
  if (og != null) return og;

  final iconPatterns = [
    RegExp(r'''<link[^>]+rel=["'][^"']*icon[^"']*["'][^>]+href=["']([^"']+)["']''',
        caseSensitive: false),
    RegExp(r'''<link[^>]+href=["']([^"']+)["'][^>]+rel=["'][^"']*icon[^"']*["']''',
        caseSensitive: false),
  ];
  for (final re in iconPatterns) {
    final href = re.firstMatch(html)?.group(1)?.trim();
    if (href != null && href.isNotEmpty) {
      if (href.startsWith('http')) return href;
      final resolved = Uri.tryParse(baseUrl)?.resolve(href);
      if (resolved != null) return resolved.toString();
    }
  }
  final base = Uri.tryParse(baseUrl);
  if (base != null) return base.replace(path: '/favicon.ico').toString();
  return null;
}

Future<WebMetadata> fetchWebMetadata(String url) async {
  try {
    final response = await http.get(
      Uri.parse(url),
      headers: {'User-Agent': 'SBA/1.0 (Mozilla/5.0 compatible)'},
    ).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) return const WebMetadata();

    final html = response.body;
    return WebMetadata(
      title: _extractTitle(html),
      imageUrl: _extractFavicon(html, url),
      description: _extractMeta(html, 'description') ??
          _extractMeta(html, 'og:description'),
    );
  } catch (_) {
    return const WebMetadata();
  }
}
