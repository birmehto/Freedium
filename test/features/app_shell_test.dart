import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppShell', () {
    testWidgets('starts on Home', (tester) async {
      registerServices();

      await tester.pumpWidget(wrapTestApp(child: const AppShell()));
      await tester.pumpAndSettle();

      expect(find.text('ARTICLE URL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switches to the library and back to settings', (tester) async {
      registerServices();

      await tester.pumpWidget(wrapTestApp(child: const AppShell()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('Your library'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Dark Mode'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('ARTICLE URL'), findsOneWidget);
    });

    testWidgets('the tab bar grows at 2x text instead of clipping', (
      tester,
    ) async {
      registerServices();

      Future<double> tabBarHeightAt(double scale) async {
        await tester.pumpWidget(
          wrapTestApp(
            child: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: const AppShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        return tester.getSize(find.byKey(const ValueKey('app-tab-bar'))).height;
      }

      final normal = await tabBarHeightAt(1);
      final large = await tabBarHeightAt(2);

      // A fixed 64 clipped the labels once the system text scale doubled.
      expect(normal, greaterThanOrEqualTo(64));
      expect(large, greaterThan(normal));

      // Growing the bar must not leave the page body at zero height, which is
      // what a column filling a loose parent did.
      expect(
        tester.getSize(find.byType(IndexedStack)).height,
        greaterThan(300),
      );

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Dark Mode'), findsOneWidget);
    });
  });
}
