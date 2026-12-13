import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/core/reader/reader_theme.dart';
import 'package:freedium/features/article/controllers/article_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart'
    show LoadRequestMethod, WebViewController;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show PlatformWebViewController, PlatformWebViewControllerCreationParams;

import '../../helpers/test_env.dart';

/// Covers how the reader reacts to what the stylesheet injector reports back:
/// a document that is not ready yet is retried once, and anything else is left
/// alone instead of being hammered in a loop.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestServices services;
  late ProviderContainer container;
  late ArticleController controller;

  setUp(() {
    services = registerServices();
    container = ProviderContainer(
      parent: services.container,
      // ignore: invalid_use_of_internal_member
      onError: (_, _) {},
    );
    controller = container.read(articleControllerProvider.notifier);
  });

  tearDown(() => container.dispose());

  test('applies once and stops when the document is ready', () async {
    final page = _ScriptedWebViewController(['ok']);
    controller.webViewController = page;

    await controller.injectCustomCSS();

    expect(page.injectionCount, 1);
  });

  test('retries once when the document has no root yet', () async {
    final page = _ScriptedWebViewController(['retry', 'ok']);
    controller.webViewController = page;

    await controller.injectCustomCSS();

    expect(page.injectionCount, 2);
  });

  test('gives up after the retry instead of looping', () async {
    final page = _ScriptedWebViewController(['retry', 'retry', 'retry']);
    controller.webViewController = page;

    await controller.injectCustomCSS();

    expect(page.injectionCount, 2);
  });

  test('a refused stylesheet is reported, not retried', () async {
    final page = _ScriptedWebViewController(['error']);
    controller.webViewController = page;

    await controller.injectCustomCSS();

    expect(page.injectionCount, 1);
  });
}

/// A WebView stand-in that answers the injector with a scripted sequence of
/// statuses and counts how many times it was asked to apply the stylesheet.
class _ScriptedWebViewController extends WebViewController {
  _ScriptedWebViewController(this._statuses)
    : super.fromPlatform(_FakePlatformWebViewController());

  final List<String> _statuses;
  int injectionCount = 0;

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    if (!javaScript.contains(ReaderTheme.customCssId)) return '{}';

    final index = injectionCount < _statuses.length
        ? injectionCount
        : _statuses.length - 1;
    injectionCount++;
    return '"${_statuses[index]}"';
  }

  @override
  Future<void> runJavaScript(String javaScript) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> loadRequest(
    Uri uri, {
    LoadRequestMethod method = LoadRequestMethod.get,
    Map<String, String> headers = const <String, String>{},
    Uint8List? body,
  }) async {}

  @override
  Future<void> reload() async {}
}

class _FakePlatformWebViewController extends PlatformWebViewController {
  _FakePlatformWebViewController()
    : super.implementation(const PlatformWebViewControllerCreationParams());
}
