import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/favorite_article.dart';
import '../providers/service_providers.dart';

/// The user's library. Favorites live here rather than in the raw store so both
/// the Favorites screen and the reader observe a single reactive source.
final libraryControllerProvider =
    NotifierProvider<LibraryController, List<FavoriteArticle>>(
      LibraryController.new,
    );

class LibraryController extends Notifier<List<FavoriteArticle>> {
  @override
  List<FavoriteArticle> build() =>
      List.unmodifiable(ref.watch(storageServiceProvider).library.favorites);

  bool isFavorite(String url) =>
      state.any((article) => article.url.trim() == url.trim());

  Future<void> toggle(FavoriteArticle article) async {
    await ref.read(storageServiceProvider).library.toggleFavorite(article);
    _refresh();
  }

  Future<void> remove(String url) async {
    final storage = ref.read(storageServiceProvider);
    await storage.library.removeFromFavorites(url);
    await storage.library.removeMeta(url);
    await storage.cache.remove(url);
    _refresh();
  }

  void _refresh() {
    state = List.unmodifiable(
      ref.read(storageServiceProvider).library.favorites,
    );
  }
}
