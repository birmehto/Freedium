import 'dart:async';

import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Shared baseline hardening applied to every in-app WebView in the reader
/// feature (article viewer and in-app link browser).
///
/// Pass [showScrollBars] = false to hide the native side scroll bar. The
/// article reader does this because it draws its own reading-progress bar at
/// the top, so the platform's fading side scrollbar is redundant clutter.
void configureSafeWebView(
  WebViewController controller, {
  required bool enableZoom,
  bool showScrollBars = true,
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

  // The Android WebView draws its scrollbars natively, so CSS cannot remove
  // them reliably; toggling them on the platform view is the authoritative fix.
  final platform = controller.platform;
  if (platform is AndroidWebViewController) {
    unawaited(platform.setVerticalScrollBarEnabled(showScrollBars));
    unawaited(platform.setHorizontalScrollBarEnabled(showScrollBars));
  }
}
