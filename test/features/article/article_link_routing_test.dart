import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/features/article/widgets/article_webview.dart';

void main() {
  const allowed = {
    'freedium-mirror.cfd',
    'archive.ph',
    'archive.is',
    'archive.today',
  };

  group('classifyReaderLink', () {
    test('allows mirror hosts and aliases inside the reader', () {
      expect(
        classifyReaderLink(
          'https://freedium-mirror.cfd/https%3A%2F%2Fmedium.com%2Fa',
          allowedHosts: allowed,
        ),
        ReaderLinkAction.navigate,
      );
      expect(
        classifyReaderLink(
          'https://ARCHIVE.TODAY/abc123',
          allowedHosts: allowed,
        ),
        ReaderLinkAction.navigate,
      );
    });

    test('opens external http/https article links in the in-app browser', () {
      expect(
        classifyReaderLink(
          'https://github.com/birmehto/Freedium',
          allowedHosts: allowed,
        ),
        ReaderLinkAction.openInApp,
      );
      expect(
        classifyReaderLink('http://example.com/docs', allowedHosts: allowed),
        ReaderLinkAction.openInApp,
      );
    });

    test('hands mailto, tel, and sms links to the OS', () {
      expect(
        classifyReaderLink('mailto:hello@example.com', allowedHosts: allowed),
        ReaderLinkAction.openExternal,
      );
      expect(
        classifyReaderLink('tel:+15551234567', allowedHosts: allowed),
        ReaderLinkAction.openExternal,
      );
      expect(
        classifyReaderLink('sms:+15551234567', allowedHosts: allowed),
        ReaderLinkAction.openExternal,
      );
    });

    test('blocks unsafe and malformed URLs', () {
      for (final bad in [
        'javascript:alert(1)',
        'file:///etc/passwd',
        'data:text/html,<script>alert(1)</script>',
        'content://com.example/secret',
        'https://',
        'not a valid url',
      ]) {
        expect(
          classifyReaderLink(bad, allowedHosts: allowed),
          ReaderLinkAction.block,
          reason: 'Expected $bad to be blocked',
        );
      }
    });

    test('always allows subframe loads', () {
      expect(
        classifyReaderLink(
          'https://www.youtube.com/embed/xyz',
          allowedHosts: allowed,
          isMainFrame: false,
        ),
        ReaderLinkAction.navigate,
      );
    });
  });

  group('unwrapRedirectUrl', () {
    test('extracts destination from common outbound redirectors', () {
      expect(
        unwrapRedirectUrl(
          'https://medium.com/r/?url=https%3A%2F%2Fgithub.com%2Fflutter%2Fflutter',
        ),
        'https://github.com/flutter/flutter',
      );
      expect(
        unwrapRedirectUrl(
          'https://l.facebook.com/l.php?u=https%3A%2F%2Fexample.com%2Fpost',
        ),
        'https://example.com/post',
      );
      expect(
        unwrapRedirectUrl(
          'https://www.google.com/url?q=https%3A%2F%2Fflutter.dev%2Fdocs',
        ),
        'https://flutter.dev/docs',
      );
    });

    test('leaves direct and unsafe targets unchanged', () {
      expect(
        unwrapRedirectUrl('https://github.com/birmehto/Freedium'),
        'https://github.com/birmehto/Freedium',
      );
      expect(
        unwrapRedirectUrl('https://medium.com/r/?url=javascript%3Aalert(1)'),
        'https://medium.com/r/?url=javascript%3Aalert(1)',
      );
    });
  });
}
