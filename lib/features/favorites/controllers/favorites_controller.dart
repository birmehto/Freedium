import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show TextEditingController;

import '../../../core/controllers/library_controller.dart';
import '../../../core/models/favorite_article.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/storage/article_cache_store.dart';

/// Watches the article cache and invalidates the owning provider whenever the
/// number of stored offline copies changes.
ArticleCacheStore _watchCacheStore(Ref ref) {
  final cache = ref.watch(storageServiceProvider).cache;
  void onCacheChanged() => ref.invalidateSelf();
  cache.cachedCount.addListener(onCacheChanged);
  ref.onDispose(() => cache.cachedCount.removeListener(onCacheChanged));
  return cache;
}

/// URLs that currently have an offline HTML copy stored in the article cache.
final cachedArticleUrlsProvider = FutureProvider<Set<String>>((ref) {
  ref.watch(libraryControllerProvider);
  return _watchCacheStore(ref).cachedUrls();
});

/// Fallback thumbnails read from cached offline HTML for favorites saved before
/// `imageUrl` was extracted on save.
final cachedArticleImagesProvider = FutureProvider<Map<String, String>>((ref) {
  final library = ref.watch(libraryControllerProvider);
  final missing = [
    for (final item in library)
      if (item.imageUrl == null || item.imageUrl!.trim().isEmpty) item.url,
  ];
  if (missing.isEmpty) return const {};

  return _watchCacheStore(ref).cachedImageUrlsFor(missing);
});

/// Pure filter shared by [filteredFavoritesProvider] and [FavoritesController].
List<FavoriteArticle> _filterFavorites(
  List<FavoriteArticle> items,
  String rawQuery,
) {
  final query = rawQuery.trim().toLowerCase();
  if (query.isEmpty) return items;

  bool matches(String? value) =>
      value != null && value.toLowerCase().contains(query);

  return items
      .where(
        (item) =>
            item.title.toLowerCase().contains(query) ||
            matches(item.author) ||
            matches(item.domain),
      )
      .toList();
}

/// Memoized filtered view of the user's library.
final filteredFavoritesProvider = Provider<List<FavoriteArticle>>((ref) {
  final items = ref.watch(libraryControllerProvider);
  final query = ref.watch(
    favoritesControllerProvider.select((state) => state.searchQuery),
  );
  return _filterFavorites(items, query);
});

class FavoritesState {
  const FavoritesState({this.searchQuery = '', this.dismissEpoch = 0});

  final String searchQuery;

  /// Bumped when a swipe is cancelled so dismissible rows rebuild in place.
  final int dismissEpoch;

  FavoritesState copyWith({String? searchQuery, int? dismissEpoch}) {
    return FavoritesState(
      searchQuery: searchQuery ?? this.searchQuery,
      dismissEpoch: dismissEpoch ?? this.dismissEpoch,
    );
  }
}

final favoritesControllerProvider =
    NotifierProvider<FavoritesController, FavoritesState>(
      FavoritesController.new,
    );

class FavoritesController extends Notifier<FavoritesState> {
  /// The search field's text. Owned here so the clear control can empty both
  /// the box and the filtered list from one place.
  late TextEditingController searchController;

  @override
  FavoritesState build() {
    final controller = TextEditingController();
    searchController = controller;
    ref.onDispose(controller.dispose);
    return const FavoritesState();
  }

  /// URLs with a removal in flight, so a double tap cannot start two cascades.
  final Set<String> _removing = <String>{};

  /// URLs whose remove-confirmation dialog is open. A full swipe reports both
  /// the primary delete action and the list's `onDismiss`; without this guard
  /// the "keep?" dialog would be pushed twice.
  final Set<String> _confirmingRemoval = <String>{};

  bool startRemovalConfirm(String url) => _confirmingRemoval.add(url.trim());

  void endRemovalConfirm(String url) => _confirmingRemoval.remove(url.trim());

  List<FavoriteArticle> get favorites => ref.read(libraryControllerProvider);

  String get trimmedQuery => state.searchQuery.trim();

  List<FavoriteArticle> get filteredFavorites =>
      _filterFavorites(favorites, state.searchQuery);

  /// Removes an article, its cached metadata and its saved body together.
  Future<void> removeFavorite(String url) async {
    final key = url.trim();
    if (key.isEmpty || !_removing.add(key)) return;

    try {
      await ref.read(libraryControllerProvider.notifier).remove(key);
    } finally {
      _removing.remove(key);
    }
  }

  void bumpDismissEpoch() {
    state = state.copyWith(dismissEpoch: state.dismissEpoch + 1);
  }

  void onSearchChanged(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearSearch() {
    searchController.clear();
    state = state.copyWith(searchQuery: '');
  }
}
