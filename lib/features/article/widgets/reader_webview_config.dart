import 'dart:async';

import 'package:webview_flutter/webview_flutter.dart';

/// Shared baseline hardening applied to every in-app WebView in the reader
/// feature (article viewer and in-app link browser).
void configureSafeWebView(
  WebViewController controller, {
  required bool enableZoom,
}) {
  unawaited(controller.setJavaScriptMode(JavaScriptMode.unrestricted));
  unawaited(controller.enableZoom(enableZoom));
  // Avoid rubber-band glow fighting vertical article scrolling.
  unawaited(controller.setOverScrollMode(WebViewOverScrollMode.never));
  unawaited(controller.setOnJavaScriptAlertDialog((_) => Future<void>.value()));
  unawaited(
    controller.setOnJavaScriptConfirmDialog((_) => Future<bool>.value(false)),
  );
  unawaited(
    controller.setOnJavaScriptTextInputDialog((_) => Future<String>.value('')),
  );
}
