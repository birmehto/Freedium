import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/core/reader/models/reader_settings.dart';
import 'package:freedium/core/reader/models/reader_theme_mode.dart';
import 'package:freedium/core/reader/reader_theme.dart';

String _css({
  ReaderThemeMode mode = ReaderThemeMode.system,
  String fontFamily = 'System',
  double fontSize = 17,
  bool systemDark = false,
}) {
  return ReaderTheme.getCss(
    settings: ReaderSettings(
      themeMode: mode,
      fontFamily: fontFamily,
      fontSize: fontSize,
    ),
    systemDark: systemDark,
  );
}

void main() {
  group('getCss', () {
    test('emits a non-empty stylesheet for every theme', () {
      for (final mode in ReaderThemeMode.values) {
        for (final systemDark in [false, true]) {
          final css = _css(mode: mode, systemDark: systemDark);
          expect(css, isNotEmpty, reason: 'empty CSS for $mode/$systemDark');
          expect(css, contains('color-scheme:'));
        }
      }
    });

    test('System font emits no font-family override', () {
      expect(_css(), isNot(contains('font-family:')));
    });

    test('a named font is quoted and followed by a fallback stack', () {
      final css = _css(fontFamily: 'Georgia');
      expect(css, contains('font-family: "Georgia"'));
      expect(css, contains('system-ui'));
    });

    test('font size is applied in px', () {
      expect(_css(fontSize: 22), contains('font-size: 22.0px'));
    });

    test('font size is clamped to the supported range', () {
      expect(_css(fontSize: 900), contains('font-size: 28.0px'));
      expect(_css(fontSize: 1), contains('font-size: 12.0px'));
    });

    test('a dark theme uses a dark color scheme and vice versa', () {
      expect(_css(mode: ReaderThemeMode.dark), contains('color-scheme: dark'));
      expect(
        _css(mode: ReaderThemeMode.light),
        contains('color-scheme: light'),
      );
      expect(
        _css(mode: ReaderThemeMode.sepia),
        contains('color-scheme: light'),
      );
    });

    test('system theme follows the platform brightness', () {
      expect(_css(systemDark: true), contains('color-scheme: dark'));
      expect(_css(), contains('color-scheme: light'));
    });

    test('every theme reaches a distinct background color', () {
      final backgrounds = ReaderThemeMode.values
          .map((m) => _css(mode: m))
          .toSet();

      // system resolves to light, so five modes collapse to four palettes.
      expect(backgrounds.length, 4);
    });

    test('does not contain article images', () {
      // `content-visibility: auto` gives every offscreen image size
      // containment, and the WebView scroller stops responding to drags when
      // contained content is revealed underneath it. The reader's own scroll
      // gesture is not worth an image-loading optimisation.
      final css = _css();

      expect(css, isNot(contains('content-visibility')));
      expect(css, isNot(contains('contain-intrinsic-size')));
    });

    test('emits colorful syntax highlighting rules for code blocks', () {
      final darkCss = _css(mode: ReaderThemeMode.dark);
      final lightCss = _css(mode: ReaderThemeMode.light);

      expect(darkCss, contains('.token.keyword'));
      expect(darkCss, contains('.hljs-keyword'));
      expect(darkCss, contains('.token.string'));
      expect(darkCss, contains('.token.function'));
      expect(lightCss, contains('.token.keyword'));
      expect(lightCss, contains('.token.string'));
    });

    test('keeps inline code wrapping and link descendants legible', () {
      final css = _css();

      expect(css, contains('display: inline !important;'));
      expect(css, contains('box-decoration-break: clone !important;'));
      expect(css, contains('article :is(a, .prose a) :not('));
    });

    test('keeps code monospace when a custom body font is selected', () {
      final customCss = _css(fontFamily: 'Georgia');

      expect(customCss, contains('font-family: "Georgia"'));
      expect(customCss, contains('ui-monospace'));
    });

    test('styles reading progress, optimal measure, and inline semantics', () {
      final css = _css();

      expect(css, contains('max-width: 70ch'));
      expect(css, contains('#freedium-read-progress'));
      expect(css, contains('article mark'));
      expect(css, contains('article hr'));
      expect(css, contains('article kbd'));
    });
  });

  group('font family sanitization', () {
    test('rejects a value that tries to close the declaration', () {
      final css = _css(fontFamily: 'Georgia"; } body { display: none } .x{');

      expect(css, isNot(contains('font-family:')));
      // The payload tried to close the declaration and open a new rule.
      expect(css, isNot(contains('Georgia"')));
      expect(css, isNot(contains('.x{')));
    });

    test('rejects rather than partially repairing a hostile value', () {
      // Repairing would yield a bogus family name such as "Merriweatherscript"
      // and hide the fact that the stored preference was corrupt.
      final css = _css(fontFamily: 'Merriweather"><script>');

      expect(css, isNot(contains('font-family:')));
      expect(css, isNot(contains('<script>')));
    });

    test('falls back to the system font when nothing usable remains', () {
      expect(_css(fontFamily: ';;;;'), isNot(contains('font-family:')));
      expect(_css(fontFamily: '   '), isNot(contains('font-family:')));
      expect(_css(fontFamily: ''), isNot(contains('font-family:')));
    });

    test('accepts the family names the settings sheet offers', () {
      for (final family in ['Georgia', 'Inter', 'Merriweather']) {
        expect(_css(fontFamily: family), contains('font-family: "$family"'));
      }
    });

    test('drops an absurdly long family name', () {
      expect(_css(fontFamily: 'A' * 500), isNot(contains('font-family:')));
    });
  });

  group('injectCssScript', () {
    test('embeds the stylesheet as a JSON string, not raw text', () {
      final script = ReaderTheme.injectCssScript('body { color: red }');

      expect(script, contains('var nextCss = "body { color: red }";'));
      expect(script, contains(ReaderTheme.customCssId));
    });

    test('a stylesheet cannot break out of the script string', () {
      const hostile = 'body { color: red }"; alert(1); var x = "';
      final script = ReaderTheme.injectCssScript(hostile);

      // The payload must survive encoding as a JavaScript string literal and
      // decode back to exactly the original stylesheet.
      final literal = RegExp('var nextCss = (.*);')
          .firstMatch(script)!
          .group(1)!;

      expect(jsonDecode(literal), hostile);
    });

    test('removes the early flash-prevention stylesheet', () {
      // Otherwise the document keeps two full copies of the stylesheet alive
      // for the whole session.
      expect(ReaderTheme.injectCssScript('a{}'), contains('early-flash'));
    });

    test('updates the existing stylesheet instead of replacing it', () {
      final script = ReaderTheme.injectCssScript('a{}');

      // Reusing the node keeps the sheet's place in the cascade and spares the
      // engine a second parse of a multi-kilobyte stylesheet.
      expect(script, contains('custom-reader-style'));
      expect(
        script,
        contains('document.getElementById("custom-reader-style")'),
      );
      expect(script, isNot(contains('previous.remove()')));
    });

    test('leaves an unchanged stylesheet alone', () {
      // This script runs on every page-finished callback and every settings
      // change; re-parsing identical CSS is the thing to avoid.
      final script = ReaderTheme.injectCssScript('a{}');

      expect(script, contains('if (style.textContent !== nextCss)'));
    });

    test('reports whether it applied the sheet or needs another try', () {
      final script = ReaderTheme.injectCssScript('a{}');

      expect(script, contains("status = 'retry';"));
      expect(script, contains("status = 'error';"));
      expect(script, contains('return status;'));
    });

    test('blocks host touchmove handlers that cancel native scrolling', () {
      final script = ReaderTheme.injectCssScript('a{}');

      expect(script, contains('__freediumTouchScroll'));
      expect(script, contains('stopImmediatePropagation'));
      expect(script, contains('capture: true'));
    });

    test(
      'clears early timer, promotes lazy images, and skips sync on retry',
      () {
        final script = ReaderTheme.injectCssScript('a{}');

        expect(script, contains('__freediumEarlyTimer'));
        expect(script, contains('data-src'));
        expect(script, contains('data-srcset'));
        expect(script, contains('__freediumReadProgress'));
        expect(script, contains('freedium-read-progress'));
        expect(script, contains("if (status !== 'retry')"));
      },
    );

    test('extractArticleHtmlJs strips the reading progress bar', () {
      expect(
        ReaderTheme.extractArticleHtmlJs,
        contains('#freedium-read-progress'),
      );
    });
  });

  group('metadata script', () {
    test('strips the mirror suffix from the document title', () {
      // A mirror's own <title> ends in " - Freedium" / "— Freedium Mirror";
      // falling back to it would leak that suffix into the library and dialog.
      const script = ReaderTheme.extractMetaJs;

      expect(script, contains(r'[|\u2013\u2014-]'));
      expect(script, contains('Freedium'));
      expect(script, contains('Mirror'));
    });

    test('extracts an article image URL preferring og:image', () {
      const script = ReaderTheme.extractMetaJs;

      expect(script, contains('meta[property="og:image"]'));
      expect(script, contains('imageUrl'));
    });
  });

  group('earlyStyleInjector', () {
    test('carries the same stylesheet as the regular injector', () {
      const settings = ReaderSettings();
      final early = ReaderTheme.earlyStyleInjector(
        settings: settings,
        systemDark: false,
      );

      expect(early, contains('freedium-early-flash-prevention'));
      expect(early, contains('color-scheme: light'));
    });

    test('waits for a document root instead of failing at document start', () {
      final early = ReaderTheme.earlyStyleInjector(
        settings: const ReaderSettings(),
        systemDark: false,
      );

      expect(early, contains('if (!root) return false;'));
      expect(early, contains('setInterval'));
      expect(early, contains('getElementById(id)'));
      expect(early, contains('getElementById(finalId)'));
      expect(early, contains('__freediumEarlyTimer'));
    });
  });

  group('startupScript', () {
    test('carries the early stylesheet and the popup guard', () {
      final script = ReaderTheme.startupScript(
        settings: const ReaderSettings(),
        systemDark: true,
      );

      expect(script, contains('freedium-early-flash-prevention'));
      expect(script, contains("Object.defineProperty(window, 'open'"));
      expect(script, contains('color-scheme: dark'));
    });
  });

  group('host mode sync', () {
    late String early;
    late String injected;

    setUp(() {
      early = ReaderTheme.earlyStyleInjector(
        settings: const ReaderSettings(),
        systemDark: false,
      );
      injected = ReaderTheme.injectCssScript(_css());
    });

    test('both injectors carry the sync script', () {
      expect(early, contains(ReaderTheme.hostModeSyncJs));
      expect(injected, contains(ReaderTheme.hostModeSyncJs));
    });

    test('runs only after the stylesheet is in the document', () {
      // The script reads `color-scheme` to learn the reader's mode. Running
      // first would leave it falling back to the platform brightness and
      // override an explicitly chosen light or sepia theme.
      for (final script in [early, injected]) {
        expect(
          script.indexOf(ReaderTheme.hostModeSyncJs),
          greaterThan(script.lastIndexOf('appendChild(style)')),
        );
      }
    });

    test('takes the mode from the stylesheet instead of a baked-in value', () {
      // One script serves every theme, so it must not carry a palette of its
      // own or the next theme to ship would need a new one.
      for (final color in ['#1b1915', '#000000', '#f4ecd8', '#fbfaf7']) {
        expect(ReaderTheme.hostModeSyncJs, isNot(contains(color)));
      }

      expect(
        ReaderTheme.hostModeSyncJs,
        contains('getComputedStyle(document.documentElement).colorScheme'),
      );
    });

    test('claims the switches sites gate a dark palette behind', () {
      expect(ReaderTheme.hostModeSyncJs, contains("['dark', 'dark-mode']"));
      expect(
        ReaderTheme.hostModeSyncJs,
        contains("['data-theme', 'data-color-mode']"),
      );
    });

    test('repairs code colors rather than flattening the highlighting', () {
      const script = ReaderTheme.hostModeSyncJs;

      // A blanket override would also nuke palettes that already read.
      expect(script, contains('if (keep >= MIN_CONTRAST || replace <= keep)'));
      expect(script, isNot(contains('pre span')));
    });

    test('installs its observers once per document', () {
      // The stylesheet is re-injected on every settings change.
      expect(ReaderTheme.hostModeSyncJs, contains('window[INSTALLED]'));
    });

    test('restores its own overrides before re-measuring', () {
      // Otherwise a theme change would compare the previous repair against the
      // new palette and keep a color the host no longer asks for.
      const script = ReaderTheme.hostModeSyncJs;
      expect(script, contains('function restore()'));
      expect(
        script.indexOf('restore();'),
        lessThan(script.indexOf('var pending')),
      );
    });

    test('never watches the whole document', () {
      // Code blocks can arrive after load, which used to be the reason for a
      // `subtree` observer. It made the reader participate in page load: the
      // callback ran a document-wide query plus style reads on every mutation,
      // saturating the main thread so a scroll gesture never got processed.
      // Late code is repaired by the re-injection instead.
      const script = ReaderTheme.hostModeSyncJs;
      expect(script, isNot(contains('subtree: true')));
      expect(script, isNot(contains('childList: true')));
      expect(script, isNot(contains('querySelector(\'pre, code\')')));
    });

    test('still guards the mode against a theme watcher', () {
      // The cheap observer it does keep is scoped to the root's own attributes.
      const script = ReaderTheme.hostModeSyncJs;
      expect(script, contains('hostModeDrifted'));
      expect(script, contains("attributeFilter: ['class', 'style']"));
    });

    test('still repairs code colors on every run', () {
      // Removing the observer must not mean repairCodeColors stops running.
      const script = ReaderTheme.hostModeSyncJs;
      expect(script, contains('repairCodeColors'));
      expect(script, contains("addEventListener('load', schedule)"));
      expect(
        script.indexOf('apply();'),
        lessThan(script.indexOf('if (window[INSTALLED]) return;')),
      );
    });
  });

  group('popup blocking', () {
    const script = ReaderTheme.popupBlockingJs;

    test('stops new windows at the source and navigates clicked links', () {
      // The plugin auto-enables `supportMultipleWindows`, so `window.open`
      // and `target="_blank"` clicks must never reach `onCreateWindow`, whose
      // first load can land back in this WebView.
      expect(script, contains("Object.defineProperty(window, 'open'"));
      expect(script, contains('closest(event.target, \'a\')'));
      expect(script, contains('preventDefault'));
      expect(script, contains('window.location.assign(href)'));
      expect(script, contains('__freediumPopupGuard'));
      expect(script, contains('el.nodeType !== 1'));
    });

    test('keeps only the guard, not platform- or CSS-owned work', () {
      // Alert/confirm/prompt are suppressed by the view's platform handlers
      // and overlays are hidden by the stylesheet, so the script must not
      // carry a second copy of either.
      expect(script, isNot(contains('silenceJsDialogs')));
      expect(script, isNot(contains('stripPopups')));
      expect(script, isNot(contains('data-dialog')));
      expect(script, isNot(contains('MutationObserver')));
      expect(script, isNot(contains('subtree: true')));
    });
  });

  group('readerIsDark', () {
    test('explicit themes ignore the platform brightness', () {
      for (final systemDark in [false, true]) {
        expect(
          ReaderTheme.readerIsDark(
            const ReaderSettings(themeMode: ReaderThemeMode.light),
            systemDark: systemDark,
          ),
          isFalse,
        );
        expect(
          ReaderTheme.readerIsDark(
            const ReaderSettings(themeMode: ReaderThemeMode.dark),
            systemDark: systemDark,
          ),
          isTrue,
        );
        expect(
          ReaderTheme.readerIsDark(
            const ReaderSettings(themeMode: ReaderThemeMode.oled),
            systemDark: systemDark,
          ),
          isTrue,
        );
        expect(
          ReaderTheme.readerIsDark(
            const ReaderSettings(themeMode: ReaderThemeMode.sepia),
            systemDark: systemDark,
          ),
          isFalse,
        );
      }
    });

    test('system theme follows the platform brightness', () {
      const system = ReaderSettings();
      expect(ReaderTheme.readerIsDark(system, systemDark: true), isTrue);
      expect(ReaderTheme.readerIsDark(system, systemDark: false), isFalse);
    });
  });

  group('previewColors', () {
    test('system mode follows the platform brightness', () {
      const system = ReaderSettings();
      final light = ReaderTheme.previewColors(system, systemDark: false);
      final dark = ReaderTheme.previewColors(system, systemDark: true);

      expect(light.background, isNot(dark.background));
      expect(light.text, isNot(dark.text));
    });

    test('explicit themes ignore the platform brightness', () {
      for (final systemDark in [false, true]) {
        final light = ReaderTheme.previewColors(
          const ReaderSettings(themeMode: ReaderThemeMode.light),
          systemDark: systemDark,
        );
        final oled = ReaderTheme.previewColors(
          const ReaderSettings(themeMode: ReaderThemeMode.oled),
          systemDark: systemDark,
        );

        expect(light.background, '#fbfaf7');
        expect(light.text, '#2b2823');
        expect(oled.background, '#000000');
      }
    });

    test('matches the backgrounds the stylesheet emits', () {
      for (final mode in ReaderThemeMode.values) {
        final preview = ReaderTheme.previewColors(
          ReaderSettings(themeMode: mode),
          systemDark: false,
        );
        final css = ReaderTheme.getCss(
          settings: ReaderSettings(themeMode: mode),
          systemDark: false,
        );

        expect(
          css,
          contains('background: ${preview.background} !important'),
          reason: 'preview and stylesheet disagree for $mode',
        );
      }
    });
  });

  group('hexToColor', () {
    test('parses a six-digit hex with a full alpha channel', () {
      expect(ReaderTheme.hexToColor('#fbfaf7').toARGB32(), 0xFFFBFaf7);
      expect(ReaderTheme.hexToColor('000000').toARGB32(), 0xFF000000);
    });

    test('honors an eight-digit value when one is supplied', () {
      final color = ReaderTheme.hexToColor('80112233');
      expect(color.toARGB32(), 0x80112233);
    });

    test('falls back to a visible color for garbage input', () {
      expect(ReaderTheme.hexToColor('not-hex').toARGB32(), 0xFFFFFFFF);
    });
  });
}
