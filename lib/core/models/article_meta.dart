/// Metadata extracted from a rendered article.
class ArticleMeta {
  const ArticleMeta({
    required this.title,
    this.author,
    this.publication,
    this.publishedAt,
    this.wordCount = 0,
    this.imageUrl,
  });

  factory ArticleMeta.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ArticleMeta(title: '');
    return ArticleMeta(
      title: cleanTitle(json['title'] as String? ?? ''),
      author: json['author'] as String?,
      publication: json['publication'] as String?,
      publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? ''),
      wordCount: (json['wordCount'] as num?)?.toInt() ?? 0,
      imageUrl: cleanImageUrl(json['imageUrl'] as String?),
    );
  }

  /// Keeps only non-empty `http` or `https` image URLs with a host.
  static String? cleanImageUrl(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri.toString();
  }

  /// Strips the mirror's own site suffix from a page title.
  ///
  /// Mirrors return "Story - Freedium" in the document title, and a favorite
  /// saved before the extractor learned to drop it still carries it.
  static String cleanTitle(String title) => title
      .replaceAll(
        RegExp(
          r'\s*[|\u2013\u2014-]\s*Freedium(\s+Web)?\s*$',
          caseSensitive: false,
        ),
        '',
      )
      .trim();

  final String title;
  final String? author;
  final String? publication;
  final DateTime? publishedAt;
  final int wordCount;
  final String? imageUrl;

  Map<String, dynamic> toJson() => {
    'title': title,
    'author': author,
    'publication': publication,
    'publishedAt': publishedAt?.toIso8601String(),
    'wordCount': wordCount,
    'imageUrl': imageUrl,
  };

  /// Words an average reader gets through in a minute, used for the estimate.
  static const int kWordsPerMinute = 200;

  /// Estimated reading time in whole minutes.
  int get readingTimeMinutes => (wordCount / kWordsPerMinute).ceil();
}
