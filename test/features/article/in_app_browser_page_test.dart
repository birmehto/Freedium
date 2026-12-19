import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/core/theme/app_theme.dart';
import 'package:freedium/features/article/views/in_app_browser_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewController;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show PlatformWebViewController, PlatformWebViewControllerCreationParams;

void main() {
  testWidgets('renders host header and browser controls', (tester) async {
    final controller = _FakeWebViewController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: InAppBrowserPage(
          url: 'https://www.example.com/guide',
          webViewController: controller,
        ),
      ),
    );

    expect(find.text('example.com'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(find.byTooltip('Open in browser'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('Forward'), findsOneWidget);
    expect(find.byTooltip('Reload'), findsOneWidget);
    expect(find.byTooltip('Share'), findsOneWidget);

    await tester.tap(find.byTooltip('Reload'));
    await tester.pump();
    expect(controller.reloadCount, 1);
  });

  testWidgets('close button pops back to the article', (tester) async {
    final controller = _FakeWebViewController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => InAppBrowserPage(
                    url: 'https://flutter.dev/docs',
                    webViewController: controller,
                  ),
                ),
              ),
              child: const Text('Open link'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('flutter.dev'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Open link'), findsOneWidget);
  });
}

class _FakeWebViewController extends WebViewController {
  _FakeWebViewController()
    : super.fromPlatform(_FakePlatformWebViewController());

  int reloadCount = 0;

  @override
  Future<void> reload() async {
    reloadCount++;
  }
}

class _FakePlatformWebViewController extends PlatformWebViewController {
  _FakePlatformWebViewController()
    : super.implementation(const PlatformWebViewControllerCreationParams());
}
