import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show OrderingTerm, Value, Variable;
import 'package:flutter/foundation.dart' show ValueNotifier;

import '../models/article_meta.dart';
import '../utils/app_log.dart';
import 'app_database.dart';

/// On-device copies of rendered articles, so a favorite stays readable when the
/// network or every mirror is unavailable.
///
/// An article is only here because the reader favorited it, so the table is the
/// reader's own shelf rather than a side effect of reading: the reader drops a
/// copy with [remove], and the ceiling below is the only thing that ever takes
/// one away on its own.
///
/// Bodies live in their own table instead of the key-value store because they
/// are large and only ever needed one at a time: [read] pulls a single row when
/// the reader actually needs it, and nothing is held in memory while the app is
/// idle.
class ArticleCacheStore {
  ArticleCacheStore(this._database);

  /// Soft ceiling on the total size of the stored articles. The least recently
  /// saved are evicted past it, so storage cannot grow without bound on a device
  /// that keeps a lot of long-form writing.
  static const int maxCacheBytes = 24 * 1024 * 1024;

  /// An article whose markup exceeds this is not cached at all.
  ///
  /// A single pathological page (an infinite feed, a generated table) would
  /// otherwise evict everything else and still be useless offline.
  static const int maxArticleBytes = 2 * 1024 * 1024;

  /// How many candidates one eviction query reads at a time.
  static const int _evictionBatchSize = 8;

  /// Hard cap on eviction passes inside a single save to keep writes bounded.
  static const int _maxEvictionPasses = 16;

  final AppDatabase _database;

  final cachedCount = ValueNotifier<int>(0);
  final cachedBytes = ValueNotifier<int>(0);

  /// The saved copy of [url], or `null` when nothing is cached for it.
  Future<CachedArticle?> read(String url) async {
    final key = url.trim();
    if (key.isEmpty) return null;

    return (_database.select(
      _database.cachedArticles,
    )..where((table) => table.url.equals(key))).getSingleOrNull();
  }

  /// Whether a saved copy of [url] exists, without reading its body.
  Future<bool> contains(String url) async {
    final key = url.trim();
    if (key.isEmpty) return false;

    final row =
        await (_database.selectOnly(_database.cachedArticles)
              ..addColumns([_database.cachedArticles.url])
              ..where(_database.cachedArticles.url.equals(key))
              ..limit(1))
            .getSingleOrNull();

    return row != null;
  }

  /// URLs that currently have an offline HTML copy stored (reads no bodies).
  Future<Set<String>> cachedUrls() async {
    final rows = await (_database.selectOnly(
      _database.cachedArticles,
    )..addColumns([_database.cachedArticles.url])).get();

    return {for (final row in rows) ?row.read(_database.cachedArticles.url)};
  }

  /// Extracts a lead thumbnail URL from cached HTML for each requested [urls]
  /// entry that is stored offline.
  ///
  /// Used only as a fallback for favorites saved before `imageUrl` was
  /// captured on save.
  Future<Map<String, String>> cachedImageUrlsFor(Iterable<String> urls) async {
    final keys = {for (final url in urls) url.trim()}..remove('');
    if (keys.isEmpty) return const {};

    final rows = await (_database.select(
      _database.cachedArticles,
    )..where((table) => table.url.isIn(keys))).get();

    final result = <String, String>{};
    for (final row in rows) {
      final image = extractFirstImageUrl(row.html, baseUrl: row.url);
      if (image != null) result[row.url] = image;
    }
    return result;
  }

  static final RegExp _imgTagPattern = RegExp(
    r'<img\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _srcAttrPattern = RegExp(
    r'''\b(?:data-src|data-original|data-lazy-src|src)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))''',
    caseSensitive: false,
  );
  static final RegExp _sizeAttrPattern = RegExp(
    r'''\b(?:width|height)\s*=\s*["']?(\d+)["']?''',
    caseSensitive: false,
  );
  static final RegExp _smallOrDecorativePattern = RegExp(
    r'rounded-full|avatar|favicon|logo|emoji|/(?:fit/c/|resize:fill[:/])(?:[1-9]\d?|1[01]\d)\b',
    caseSensitive: false,
  );

  /// Picks the first likely content image URL from saved article HTML.
  static String? extractFirstImageUrl(String html, {String? baseUrl}) {
    final base = baseUrl == null ? null : Uri.tryParse(baseUrl);
    for (final match in _imgTagPattern.allMatches(html)) {
      final tag = match.group(0)!;
      if (_smallOrDecorativePattern.hasMatch(tag)) continue;

      final tooSmall = _sizeAttrPattern.allMatches(tag).any((sizeMatch) {
        final px = int.tryParse(sizeMatch.group(1) ?? '');
        return px != null && px > 0 && px < 120;
      });
      if (tooSmall) continue;

      final candidates = <String>[];
      for (final attr in _srcAttrPattern.allMatches(tag)) {
        final raw = attr.group(1) ?? attr.group(2) ?? attr.group(3) ?? '';
        final unescaped = raw
            .replaceAll('&amp;', '&')
            .replaceAll('&quot;', '"')
            .trim();
        if (unescaped.isEmpty ||
            unescaped.startsWith('data:') ||
            unescaped.startsWith('blob:')) {
          continue;
        }
        // Prefer lazy-load attributes if a non-empty src also exists.
        if (attr.group(0)!.toLowerCase().startsWith('data-')) {
          candidates.insert(0, unescaped);
        } else {
          candidates.add(unescaped);
        }
      }

      for (final candidate in candidates) {
        final resolved = base == null
            ? candidate
            : base.resolve(candidate).toString();
        final cleaned = ArticleMeta.cleanImageUrl(resolved);
        if (cleaned != null) return cleaned;
      }
    }
    return null;
  }

  /// Byte length of the stored HTML for [key], or `null` when absent.
  ///
  /// Avoids reading multi-megabyte article bodies into RAM just to track the
  /// running total on overwrite or removal.
  Future<int?> _byteSizeOfRow(String key) async {
    final row = await _database
        .customSelect(
          'SELECT LENGTH(CAST(html AS BLOB)) AS byte_count '
          'FROM cached_articles WHERE url = ? LIMIT 1',
          variables: [Variable.withString(key)],
          readsFrom: {_database.cachedArticles},
        )
        .getSingleOrNull();

    return row?.read<int>('byte_count');
  }

  /// Keeps (or refreshes) the copy of one article.
  ///
  /// Returns false when the article was too large to keep, or when the write
  /// failed, so the caller can tell "saved" from "silently skipped". Failures
  /// are logged rather than thrown: a reader must not fail because a save did.
  ///
  /// [keep] lists URLs that eviction must never touch — the favorited articles.
  /// A copy with no favorite behind it is what the ceiling is allowed to reclaim.
  Future<bool> save({
    required String url,
    required String html,
    String title = '',
    String? author,
    String? publication,
    String? domain,
    int wordCount = 0,
    Iterable<String> keep = const [],
  }) async {
    final key = url.trim();
    if (key.isEmpty || html.trim().isEmpty) return false;

    // Measured in bytes, because that is what the ceiling below is expressed
    // in: a multi-megabyte markup is far more UTF-8 than characters.
    final size = _sizeOf(html);

    if (size > maxArticleBytes) {
      appLog(
        'Skipped caching $key: $size bytes is over the per-article cap',
        name: 'Cache',
        level: LogLevel.warning,
      );
      return false;
    }

    try {
      final previousBytes = await _byteSizeOfRow(key);

      await _database
          .into(_database.cachedArticles)
          .insertOnConflictUpdate(
            CachedArticlesCompanion.insert(
              url: key,
              html: html,
              title: Value(title),
              author: Value(author),
              publication: Value(publication),
              domain: Value(domain),
              wordCount: Value(wordCount),
              savedAt: DateTime.now(),
            ),
          );

      // The new body replaced whatever was there, so only the difference counts
      // towards the total.
      cachedBytes.value += size - (previousBytes ?? 0);
      if (previousBytes == null) cachedCount.value += 1;

      await _evictOverflow(keep, protecting: key);
      return true;
    } catch (error) {
      appLog(
        'Could not cache $key: $error',
        name: 'Cache',
        level: LogLevel.error,
      );
      return false;
    }
  }

  /// Caches an article alongside the metadata the reader already extracted.
  Future<bool> saveWithMeta({
    required String url,
    required String html,
    required ArticleMeta meta,
    String? domain,
    Iterable<String> keep = const [],
  }) {
    return save(
      url: url,
      html: html,
      title: meta.title,
      author: meta.author,
      publication: meta.publication,
      domain: domain,
      wordCount: meta.wordCount,
      keep: keep,
    );
  }

  /// Drops the copy of one article, e.g. when the user removes a favorite.
  Future<void> remove(String url) async {
    final key = url.trim();
    if (key.isEmpty) return;

    final removedBytes = await _byteSizeOfRow(key);
    if (removedBytes == null) return;

    await (_database.delete(
      _database.cachedArticles,
    )..where((table) => table.url.equals(key))).go();

    _forget(removedBytes);
  }

  /// Recounts the cache, for a store that has just been opened.
  Future<void> refreshTotals() async {
    try {
      // Raw SQL because drift has no aggregate over a text column's byte
      // length, and counting in Dart would mean reading every cached body into
      // memory. CAST to BLOB is what makes LENGTH count UTF-8 bytes rather than
      // characters, which is the unit the ceiling is expressed in.
      final row = await _database
          .customSelect(
            'SELECT COUNT(*) AS item_count, '
            'COALESCE(SUM(LENGTH(CAST(cached_articles.html AS BLOB))), 0) '
            'AS byte_count FROM cached_articles',
            readsFrom: {_database.cachedArticles},
          )
          .getSingle();

      cachedCount.value = row.read<int>('item_count');
      cachedBytes.value = row.read<int>('byte_count');
    } catch (error) {
      appLog(
        'Could not read cache totals: $error',
        name: 'Cache',
        level: LogLevel.warning,
      );
    }
  }

  /// Removes the least recently saved articles until the store fits again.
  ///
  /// [protecting] is the article just written: a page that only fits because
  /// everything else went would otherwise evict itself on the way in, and the
  /// reader would get no offline copy at all.
  Future<void> _evictOverflow(
    Iterable<String> keep, {
    required String protecting,
  }) async {
    if (cachedBytes.value <= maxCacheBytes) return;

    final pinned = {for (final url in keep) url.trim()}..remove('');
    pinned.add(protecting.trim());

    // Walk batches until back under budget or no evictable rows remain.
    for (var pass = 0; pass < _maxEvictionPasses; pass++) {
      if (cachedBytes.value <= maxCacheBytes) break;

      final oldest =
          await (_database.select(_database.cachedArticles)
                ..where((table) => table.url.isNotIn(pinned))
                ..orderBy([(table) => OrderingTerm.asc(table.savedAt)])
                ..limit(_evictionBatchSize))
              .get();

      if (oldest.isEmpty) break;

      for (final row in oldest) {
        if (cachedBytes.value <= maxCacheBytes) break;

        await (_database.delete(
          _database.cachedArticles,
        )..where((table) => table.url.equals(row.url))).go();

        _forget(_sizeOf(row.html));
      }
    }

    if (cachedBytes.value > maxCacheBytes) {
      appLog(
        'Cache still over budget after eviction: ${cachedBytes.value} bytes',
        name: 'Cache',
        level: LogLevel.warning,
      );
    }
  }

  /// Size of [html] in bytes, matching what SQLite reports for the column.
  int _sizeOf(String html) => utf8.encode(html).length;

  /// Drops one article's contribution from the running totals.
  void _forget(int bytes) {
    cachedCount.value = math.max(0, cachedCount.value - 1);
    cachedBytes.value = math.max(0, cachedBytes.value - bytes);
  }
}
