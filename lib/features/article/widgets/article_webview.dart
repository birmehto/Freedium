import 'dart:async';

import 'package:flutter/foundation.dart' show Factory, visibleForTesting;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/animation/app_animator.dart';
import '../../../core/reader/reader_theme.dart';
import '../../../core/utils/app_log.dart';
import '../../../core/utils/external_launcher.dart';
import '../controllers/article_controller.dart';
import '../views/in_app_browser_page.dart';
import 'reader_webview_config.dart';

/// How the reader handles a navigation request originating from the document.
enum ReaderLinkAction {
  /// Allow the reader WebView to load the target itself.
  navigate,

  /// Open an external `http(s)` link inside the app's own browser sheet/page.
  openInApp,

  /// Hand off non-web schemes (`mailto:`, `tel:`, `sms:`) to the OS.
  openExternal,

  /// Drop malformed or unsafe schemes (`javascript:`, `file:`, `data:`).
  block,
}

/// Unwraps common outbound redirect links (`medium.com/r/?url=...`,
/// `l.facebook.com/l.php?u=...`, `google.com/url?q=...`) so tapped links open
/// directly at their destination in the in-app browser.
@visibleForTesting
String unwrapRedirectUrl(String rawUrl) {
  final uri = Uri.tryParse(rawUrl);
  if (uri == null) return rawUrl;

  final host = uri.host.toLowerCase();
  final path = uri.path.toLowerCase();
  String? target;

  if ((host == 'medium.com' || host.endsWith('.medium.com')) &&
      (path == '/r' || path == '/r/')) {
    target = uri.queryParameters['url'];
  } else if (host == 'l.facebook.com' || host == 'lm.facebook.com') {
    target = uri.queryParameters['u'];
  } else if ((host == 'www.google.com' || host == 'google.com') &&
      path == '/url') {
    target = uri.queryParameters['q'] ?? uri.queryParameters['url'];
  }

  if (target == null || target.isEmpty) return rawUrl;
  final decoded = Uri.tryParse(target);
  if (decoded == null) return rawUrl;
  final scheme = decoded.scheme.toLowerCase();
  return (scheme == 'http' || scheme == 'https') && decoded.host.isNotEmpty
      ? decoded.toString()
      : rawUrl;
}

/// Classifies a navigation target from the article WebView.
///
/// Exposed for unit tests so routing rules stay verified without a device.
@visibleForTesting
ReaderLinkAction classifyReaderLink(
  String url, {
  required Set<String> allowedHosts,
  bool isMainFrame = true,
}) {
  if (!isMainFrame) return ReaderLinkAction.navigate;

  final uri = Uri.tryParse(url);
  if (uri == null) return ReaderLinkAction.block;

  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'http' || scheme == 'https') {
    if (allowedHosts.contains(uri.host.toLowerCase())) {
      return ReaderLinkAction.navigate;
    }
    return uri.host.isNotEmpty
        ? ReaderLinkAction.openInApp
        : ReaderLinkAction.block;
  }

  if (ExternalLauncher.isExternalScheme(scheme)) {
    return ReaderLinkAction.openExternal;
  }

  return ReaderLinkAction.block;
}

/// Hosts the reader itself. Medium's desktop UA is used because the mirror
/// backends serve the paywalled desktop layout.
const String _readerUserAgent =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

class ArticleWebView extends StatefulWidget {
  const ArticleWebView({
    required this.url,
    required this.controller,
    super.key,
  });

  /// The mirror-proxied URL to load first.
  ///
  /// Read once when the WebView is created. Later navigations are driven by the
  /// controller, so this widget is never rebuilt just because the loaded URL
  /// changed.
  final String url;

  /// The reader's controller, supplied by the route so that the WebView and the
  /// loaders it reports progress to share one instance.
  final ArticleController controller;

  @override
  State<ArticleWebView> createState() => _ArticleWebViewState();
}

class _ArticleWebViewState extends State<ArticleWebView> {
  ArticleController get _controller => widget.controller;

  late final WebViewController _webViewController;

  /// The URL of the document in the main frame.
  ///
  /// `flutter_inappwebview` labelled every error with `isForMainFrame`; the
  /// official plugin does not for HTTP errors on Android, where a 404 image
  /// would otherwise be mistaken for a dead mirror. Tracking the main-frame URL
  /// lets a subresource error be told apart from the document's own.
  String? _mainFrameUrl;

  /// Tracks the URL whose `onPageFinished` work has already run for the
  /// current navigation so duplicate Android WebView callbacks do not re-run
  /// CSS injection, `getComputedStyle` code scans, and metadata extraction.
  String? _finishedUrl;

  @override
  void initState() {
    super.initState();
    _webViewController = _createWebViewController();
  }

  @override
  void dispose() {
    // The controller is app-scoped: tell it the page it was driving is gone, so
    // theme and typography listeners stop running JavaScript against a WebView
    // that no longer exists.
    _controller.detachWebView(_webViewController);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(
      controller: _webViewController,
      // Eagerly claim every pointer: the WebView must see the whole gesture
      // (down, moves, up) or native scrolling and taps inside the page stall.
      // Competing recognizers are the wrong tool here — they only forward the
      // gesture after they win the arena, which drops the initial movement.
      gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
        Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
      },
    );
  }

  WebViewController _createWebViewController() {
    final webViewController = WebViewController(
      // Dialogs the page raises are the reader's to dismiss: granting a camera
      // or geolocation request from an article is never wanted.
      onPermissionRequest: (request) => unawaited(request.deny()),
    );

    final bgHex = ReaderTheme.previewColors(
      _controller.readerSettings,
      systemDark: _controller.isDarkMode,
    ).background;
    unawaited(
      webViewController.setBackgroundColor(ReaderTheme.hexToColor(bgHex)),
    );

    // The reader shows a reading-progress bar at the top, so the platform's
    // side scrollbar is redundant clutter.
    configureSafeWebView(
      webViewController,
      enableZoom: false,
      showScrollBars: false,
    );
    unawaited(webViewController.setUserAgent(_readerUserAgent));
    unawaited(
      webViewController.setNavigationDelegate(_buildNavigationDelegate()),
    );

    _controller.setWebViewController(webViewController);

    unawaited(
      webViewController.loadRequest(
        Uri.parse(widget.url),
        headers: const {'Accept-Language': 'en-US,en;q=0.9'},
      ),
    );

    return webViewController;
  }

  NavigationDelegate _buildNavigationDelegate() {
    return NavigationDelegate(
      onNavigationRequest: _onNavigationRequest,
      onPageStarted: _onPageStarted,
      onPageFinished: _onPageFinished,
      onProgress: _onProgress,
      onWebResourceError: _onWebResourceError,
      onHttpError: _onHttpError,
    );
  }

  /// Routes mirror traffic inside the reader, opens article links in the
  /// in-app browser, hands `mailto:`/`tel:`/`sms:` to the OS, and blocks
  /// unsafe schemes.
  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final targetUrl = request.isMainFrame
        ? unwrapRedirectUrl(request.url)
        : request.url;
    final action = classifyReaderLink(
      targetUrl,
      allowedHosts: _controller.allowedNavigationHosts,
      isMainFrame: request.isMainFrame,
    );

    switch (action) {
      case ReaderLinkAction.navigate:
        return NavigationDecision.navigate;
      case ReaderLinkAction.openInApp:
        unawaited(_openInApp(targetUrl));
        return NavigationDecision.prevent;
      case ReaderLinkAction.openExternal:
        unawaited(_openExternally(targetUrl));
        return NavigationDecision.prevent;
      case ReaderLinkAction.block:
        return NavigationDecision.prevent;
    }
  }

  Future<void> _openInApp(String url) async {
    if (!mounted) return;
    await Navigator.of(context)
        .push<void>(AppAnimator.pageRoute(InAppBrowserPage(url: url)));
  }

  void _onPageStarted(String url) {
    _mainFrameUrl = url;
    _finishedUrl = null;
    appLog('WebView.onPageStarted: url=$url');
    _controller.onPageStart(url);
    unawaited(_injectStartupScript());
  }

  /// Applies the reader palette before the page paints and disables popups
  /// before its own scripts can open one. Neither script can be installed at
  /// true document-start through the high-level plugin, so this runs on the
  /// earliest callback it exposes and the stylesheet retries until the
  /// document has a root.
  Future<void> _injectStartupScript() async {
    try {
      await _webViewController.runJavaScript(
        ReaderTheme.startupScript(
          settings: _controller.readerSettings,
          systemDark: _controller.isDarkMode,
        ),
      );
    } catch (error) {
      appLog(
        'Could not install the reader startup script: $error',
        name: 'Reader',
        level: LogLevel.warning,
      );
    }
  }

  void _onPageFinished(String url) {
    _mainFrameUrl = url;
    if (_finishedUrl == url) return;
    _finishedUrl = url;
    unawaited(_handlePageFinished(url));
  }

  Future<void> _handlePageFinished(String url) async {
    appLog('WebView.onPageFinished: url=$url');

    // Inject styles first so the document renders with proper typography and
    // palette before the loader is dismissed.
    await _controller.injectCustomCSS();
    _controller.onPageLoaded();
  }

  void _onProgress(int progress) {
    _controller.updateProgress(progress.toDouble());
  }

  void _onWebResourceError(WebResourceError error) {
    if (!(error.isForMainFrame ?? false)) return;

    appLog('WebView.onWebResourceError: ${error.description}');
    unawaited(_controller.onPageError(_describe(error.description)));
  }

  void _onHttpError(HttpResponseError error) {
    final requestUri = error.request?.uri;
    if (requestUri != null && !_isMainFrameRequest(requestUri)) return;

    final statusCode = error.response?.statusCode ?? 0;
    appLog('WebView.onHttpError: url=$requestUri, code=$statusCode');

    if (statusCode >= 500) {
      unawaited(_controller.handleServerError(statusCode));
    } else if (statusCode >= 400) {
      // A 4xx is about this article, not the mirror's health: archive.ph
      // answers 404 for anything it never captured, and a bot check answers
      // 403. The reader still walks to the next source, but the source keeps
      // its health — three unarchived articles must not retire a working mirror
      // for the rest of the session.
      unawaited(
        _controller.onPageError(
          statusCode == 404
              ? 'Article not found (404).'
              : 'Server error ($statusCode)',
          mirrorFailure: false,
        ),
      );
    }
  }

  /// Whether an HTTP error belongs to the document rather than a subresource.
  bool _isMainFrameRequest(Uri uri) {
    final mainFrame = _mainFrameUrl;
    if (mainFrame == null) return true;

    final parsed = Uri.tryParse(mainFrame);
    if (parsed == null) return true;

    return parsed.replace(fragment: '').toString() ==
        uri.replace(fragment: '').toString();
  }

  /// Opens [url] outside the reader, e.g. a `mailto:`/`tel:` link.
  Future<void> _openExternally(String url) =>
      ExternalLauncher.open(url, logName: 'Reader');

  /// Turns a WebView error into a message that tells the user what to try.
  static String _describe(String description) {
    final text = description.toLowerCase();

    if (text.contains('host') || text.contains('dns')) {
      return 'Cannot connect to server. Check your internet connection.';
    }
    if (text.contains('connect') || text.contains('network')) {
      return 'Connection failed. Please try again.';
    }
    if (text.contains('timeout') || text.contains('time')) {
      return 'Request timed out. Please try again.';
    }
    return 'Failed to load article: $description';
  }
}
