import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/core/models/favorite_article.dart';
import 'package:freedium/features/favorites/widgets/favorite_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  FavoriteArticle article({String title = 'A story'}) => FavoriteArticle(
    title: title,
    url: 'https://medium.com/@user/a-story',
    visitedAt: DateTime.utc(2026, 1, 15),
    author: 'Ada Lovelace',
    domain: 'medium.com',
  );

  Widget buildTile({
    required FavoriteArticle item,
    String? imageUrl,
    bool hasOfflineCopy = false,
    VoidCallback? onTap,
    VoidCallback? onDelete,
  }) {
    return wrapTestApp(
      child: Scaffold(
        body: FavoriteTile(
          item: item,
          imageUrl: imageUrl,
          hasOfflineCopy: hasOfflineCopy,
          onTap: onTap ?? () {},
          onDelete: onDelete ?? () {},
        ),
      ),
    );
  }

  group('FavoriteTile', () {
    testWidgets('shows the title and one metadata line', (tester) async {
      await tester.pumpWidget(buildTile(item: article()));
      await tester.pumpAndSettle();

      expect(find.text('A story'), findsOneWidget);
      expect(find.textContaining('Ada Lovelace'), findsOneWidget);
      expect(find.textContaining('medium.com'), findsOneWidget);
      expect(find.textContaining('2026'), findsOneWidget);
    });

    testWidgets('falls back to a title for an untitled article', (
      tester,
    ) async {
      await tester.pumpWidget(buildTile(item: article(title: '   ')));
      await tester.pumpAndSettle();

      expect(find.text('Untitled Article'), findsOneWidget);
    });

    testWidgets('opens the article when tapped', (tester) async {
      var taps = 0;

      await tester.pumpWidget(buildTile(item: article(), onTap: () => taps++));
      await tester.pumpAndSettle();

      await tester.tap(find.text('A story'));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('deletes from the trailing control', (tester) async {
      var deletes = 0;

      await tester.pumpWidget(
        buildTile(item: article(), onDelete: () => deletes++),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Remove from library'));
      await tester.pumpAndSettle();

      expect(deletes, 1);
    });

    testWidgets('shows an offline indicator when a copy is cached', (
      tester,
    ) async {
      await tester.pumpWidget(buildTile(item: article(), hasOfflineCopy: true));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Available offline'), findsOneWidget);

      await tester.pumpWidget(buildTile(item: article()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Available offline'), findsNothing);
    });

    testWidgets('always shows a left thumbnail, falling back to the app icon', (
      tester,
    ) async {
      await tester.pumpWidget(buildTile(item: article()));
      await tester.pump();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/images/app_icon.png',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(
        buildTile(
          item: article(),
          imageUrl: 'https://miro.medium.com/v2/cover.jpg',
        ),
      );
      await tester.pump();
      // A cover URL renders a network provider (wrapped in ResizeImage for the
      // cache size) rather than the asset fallback.
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is! AssetImage),
        findsWidgets,
      );
    });
  });
}
