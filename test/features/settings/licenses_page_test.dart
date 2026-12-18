import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/features/settings/views/licenses_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders licenses page without font license entries', (
    tester,
  ) async {
    await tester.pumpWidget(wrapTestApp(child: const LicensesPage()));
    await tester.pumpAndSettle();

    expect(find.text('Licenses & Credits'), findsOneWidget);
    expect(find.textContaining('MIT License'), findsWidgets);
    expect(find.textContaining('Lucide Icons'), findsOneWidget);
    expect(find.textContaining('Not affiliated with'), findsOneWidget);
    expect(find.textContaining('No ads, no analytics'), findsOneWidget);

    // Font license entries were explicitly removed from this page.
    expect(find.textContaining('Source Serif 4'), findsNothing);
    expect(find.textContaining('The Inter Project Authors'), findsNothing);
    expect(find.text('FONTS'), findsNothing);
  });

  testWidgets('opens Flutter LicensePage from Open-source licenses row', (
    tester,
  ) async {
    await tester.pumpWidget(wrapTestApp(child: const LicensesPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open-source licenses'));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });
}
