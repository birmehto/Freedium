import 'dart:async';

import 'package:flutter/foundation.dart' show Factory, visibleForTesting;
import 'package:flutter/gestures.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/reader/reader_theme.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_log.dart';
import '../../../core/widgets/app_snackbar.dart';

/// Schemes safe to hand off to an external app (email, dialer, SMS).
const Set<String> _externalSchemes = {'mailto', 'tel', 'sms'};

/// Lightweight in-app browser for links tapped inside an article.
///
/// Built on `webview_flutter` (no proprietary SDKs) so readers can inspect
/// referenced pages without leaving Freedium, while keeping a one-tap handoff
/// to the system browser.
class InAppBrowserPage extends StatefulWidget {
  const InAppBrowserPage({
    required this.url,
    super.key,
    @visibleForTesting this.webViewController,
  });

  final String url;

  /// Optional controller override for widget tests that do not mount a real
  /// platform WebView.
  @visibleForTesting
  final WebViewController? webViewController;

  @override
  State<InAppBrowserPage> createState() => _InAppBrowserPageState();
}

class _InAppBrowserPageState extends State<InAppBrowserPage> {
  late final WebViewController _webViewController;
  late String _currentUrl = widget.url;
  String _title = '';
  double _progress = 0;
  bool _isLoading = true;
  bool _canGoBack = false;
  bool _canGoForward = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _webViewController = widget.webViewController ?? _createWebViewController();
  }

  WebViewController _createWebViewController() {
    final controller = WebViewController(
      onPermissionRequest: (request) => unawaited(request.deny()),
    );

    unawaited(controller.setJavaScriptMode(JavaScriptMode.unrestricted));
    unawaited(controller.enableZoom(true));
    unawaited(controller.setOverScrollMode(WebViewOverScrollMode.never));
    unawaited(
      controller.setOnJavaScriptAlertDialog((_) => Future<void>.value()),
    );
    unawaited(
      controller.setOnJavaScriptConfirmDialog((_) => Future<bool>.value(false)),
    );
    unawaited(
      controller.setOnJavaScriptTextInputDialog(
        (_) => Future<String>.value(''),
      ),
    );
    unawaited(
      controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageStarted: _onPageStarted,
          onPageFinished: _onPageFinished,
          onProgress: (progress) {
            if (!mounted) return;
            setState(() {
              _progress = (progress / 100).clamp(0.0, 1.0);
              if (progress >= 100) _isLoading = false;
            });
          },
          onWebResourceError: (error) {
            if (!(error.isForMainFrame ?? false)) return;
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _errorMessage = error.description.isEmpty
                  ? 'Failed to load this page.'
                  : error.description;
            });
          },
        ),
      ),
    );

    final uri = Uri.tryParse(widget.url);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      unawaited(controller.loadRequest(uri));
    } else {
      _isLoading = false;
      _errorMessage = 'Invalid link URL.';
    }

    return controller;
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    if (!request.isMainFrame) return NavigationDecision.navigate;

    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'http' || scheme == 'https') {
      return NavigationDecision.navigate;
    }

    if (_externalSchemes.contains(scheme)) {
      unawaited(_openExternally(request.url));
    }

    return NavigationDecision.prevent;
  }

  void _onPageStarted(String url) {
    if (!mounted) return;
    setState(() {
      _currentUrl = url;
      _isLoading = true;
      _progress = 0;
      _errorMessage = '';
    });
    // Rewrite target="_blank" links so taps stay inside this WebView instead
    // of being dropped by onCreateWindow.
    unawaited(_installPopupGuard());
  }

  Future<void> _installPopupGuard() async {
    try {
      await _webViewController.runJavaScript(ReaderTheme.popupBlockingJs);
    } catch (error) {
      appLog(
        'Could not install in-app browser popup guard: $error',
        name: 'InAppBrowser',
        level: LogLevel.warning,
      );
    }
  }

  Future<void> _onPageFinished(String url) async {
    await _installPopupGuard();
    String? title;
    bool canGoBack = false;
    bool canGoForward = false;

    try {
      title = await _webViewController.getTitle();
      canGoBack = await _webViewController.canGoBack();
      canGoForward = await _webViewController.canGoForward();
    } catch (error) {
      appLog(
        'Could not update in-app browser state: $error',
        name: 'InAppBrowser',
        level: LogLevel.warning,
      );
    }

    if (!mounted) return;
    setState(() {
      _currentUrl = url;
      _isLoading = false;
      _progress = 1;
      _canGoBack = canGoBack;
      _canGoForward = canGoForward;
      if (title != null && title.trim().isNotEmpty) {
        _title = title.trim();
      }
    });
  }

  Future<void> _goBack() async {
    if (!_canGoBack) return;
    await _webViewController.goBack();
    await _syncHistory();
  }

  Future<void> _goForward() async {
    if (!_canGoForward) return;
    await _webViewController.goForward();
    await _syncHistory();
  }

  Future<void> _syncHistory() async {
    try {
      final back = await _webViewController.canGoBack();
      final forward = await _webViewController.canGoForward();
      if (!mounted) return;
      setState(() {
        _canGoBack = back;
        _canGoForward = forward;
      });
    } catch (_) {}
  }

  Future<void> _reload() async {
    setState(() {
      _errorMessage = '';
      _isLoading = true;
      _progress = 0;
    });
    await _webViewController.reload();
  }

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Share link',
          text: _title.isNotEmpty ? '$_title\n\n$_currentUrl' : _currentUrl,
        ),
      );
    } catch (error) {
      appLog(
        'Could not share link $_currentUrl: $error',
        name: 'InAppBrowser',
        level: LogLevel.warning,
      );
      AppSnackbar.message('Could not share this link');
    }
  }

  Future<void> _openExternally([String? target]) async {
    final raw = target ?? _currentUrl;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      appLog(
        'Could not open $raw externally: $error',
        name: 'InAppBrowser',
        level: LogLevel.warning,
      );
      AppSnackbar.message('No app available to open this link');
    }
  }

  String get _displayHost {
    final uri = Uri.tryParse(_currentUrl);
    if (uri == null || uri.host.isEmpty) return _currentUrl;
    return uri.host.replaceFirst(RegExp(r'^www\.'), '');
  }

  @override
  Widget build(BuildContext context) {
    final paper = AppTheme.paper(context);
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);
    final accent = AppTheme.accent(context);

    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _canGoBack) {
          unawaited(_goBack());
        }
      },
      child: Scaffold(
        backgroundColor: paper,
        appBar: AppBar(
          backgroundColor: paper,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: const Icon(LucideIcons.x, size: 21),
            color: ink,
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _title.isNotEmpty ? _title : _displayHost,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: ink, fontWeight: FontWeight.w600),
              ),
              if (_title.isNotEmpty && _displayHost.isNotEmpty)
                Text(
                  _displayHost,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: muted),
                ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(LucideIcons.externalLink, size: 20),
              color: ink,
              tooltip: 'Open in browser',
              onPressed: _openExternally,
            ),
            const SizedBox(width: 4),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: rule),
          ),
        ),
        body: Stack(
          children: [
            if (widget.webViewController == null)
              WebViewWidget(
                controller: _webViewController,
                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                  Factory<EagerGestureRecognizer>(
                    () => EagerGestureRecognizer(),
                  ),
                },
              ),
            if (_isLoading)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: 2,
                  child: LinearProgressIndicator(
                    value: _progress > 0 && _progress < 1 ? _progress : null,
                    backgroundColor: Colors.transparent,
                    color: accent,
                    minHeight: 2,
                  ),
                ),
              ),
            if (_errorMessage.isNotEmpty)
              Positioned.fill(
                child: ColoredBox(
                  color: paper,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.globe, size: 32, color: muted),
                          const SizedBox(height: 16),
                          Text(
                            'Couldn’t load this page',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: ink),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: muted),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 12,
                            children: [
                              TextButton(
                                onPressed: _reload,
                                child: const Text('Try again'),
                              ),
                              TextButton(
                                onPressed: _openExternally,
                                child: const Text('Open in browser'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: paper,
            border: Border(top: BorderSide(color: rule)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft, size: 22),
                    color: _canGoBack ? ink : muted.withValues(alpha: 0.45),
                    tooltip: 'Back',
                    onPressed: _canGoBack ? _goBack : null,
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.chevronRight, size: 22),
                    color: _canGoForward ? ink : muted.withValues(alpha: 0.45),
                    tooltip: 'Forward',
                    onPressed: _canGoForward ? _goForward : null,
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.refreshCw, size: 20),
                    color: ink,
                    tooltip: 'Reload',
                    onPressed: _reload,
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.share2, size: 20),
                    color: ink,
                    tooltip: 'Share',
                    onPressed: _share,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
