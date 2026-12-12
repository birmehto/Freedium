import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, visibleForTesting;

import '../network/article_url.dart';
import '../utils/app_log.dart';

/// Listens for Medium links opened from another app.
///
/// The manifest registers `medium.com` as a `VIEW` target, so tapping a story
/// in a browser, a chat or a search result can land here instead of a paywall.
/// Companions [ShareIntentService], and like it owns no UI state: it publishes
/// the last link and lets Home decide what to do with it.
class DeepLinkService {
  DeepLinkService([AppLinks? links]) : _links = links ?? AppLinks();

  final AppLinks _links;

  /// Most recent article URL received through a link.
  ///
  /// A link that arrives before Home exists stays here and is picked up when
  /// Home initializes; one that arrives while Home is on screen is heard
  /// through [addListener].
  final ValueNotifier<String?> incomingUrl = ValueNotifier<String?>(null);

  StreamSubscription<Uri>? _sub;

  Future<DeepLinkService> init() async {
    // Only Android's manifest declares the intent filter.
    if (!Platform.isAndroid) return this;

    _sub = _links.uriLinkStream.listen(
      handle,
      onError: (Object error, StackTrace stackTrace) {
        appLog('Deep link stream error: $error', name: 'DeepLink');
      },
    );

    try {
      final initial = await _links.getInitialLink();
      if (initial != null) handle(initial);
    } catch (error) {
      appLog('Could not read the initial link: $error', name: 'DeepLink');
    }

    return this;
  }

  /// Marks the current link as handled.
  void consume() => incomingUrl.value = null;

  /// Publishes the Medium article in [uri], if it carries one.
  ///
  /// The manifest already filters by host, but the check is repeated: a link
  /// with a path that is not an article, or a custom publication domain the
  /// mirrors cannot serve, must not open the reader.
  @visibleForTesting
  void handle(Uri? uri) {
    if (uri == null) return;

    final url = ArticleUrl.extractFirstUrl(uri.toString());
    if (url == null || !ArticleUrl.isMedium(url)) return;

    // A link to medium.com itself is a home page, not a story; handing it to
    // the reader would replace whatever the reader was doing with nothing.
    final path = Uri.tryParse(url)?.pathSegments ?? const <String>[];
    if (!path.any((segment) => segment.isNotEmpty)) return;

    incomingUrl.value = url;
  }

  void dispose() {
    _sub?.cancel();
    incomingUrl.dispose();
  }
}
