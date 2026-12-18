import 'dart:convert';
import 'dart:ui';

import 'models/reader_settings.dart';
import 'models/reader_theme_mode.dart';

/// Builds the stylesheet and helper scripts injected into the reader WebView.
///
/// Everything here is deliberately defensive: the reader loads third-party
/// markup it does not control, so the stylesheet is reset-heavy and never
/// assumes a particular site structure.

abstract final class ReaderTheme {
  /// Id of the stylesheet used once a page has finished loading.
  static const String customCssId = 'custom-reader-style';

  /// Id of the stylesheet injected at document start to avoid a white flash
  /// before the page is ready. [injectCssScript] removes it once the real
  /// stylesheet is in place so the document never holds two copies.
  static const String _earlyCssId = 'freedium-early-flash-prevention';

  // ---------------------------------------------------------------------------
  // Theme colors
  // ---------------------------------------------------------------------------

  static const _light = _ThemeColors(
    background: '#fbfaf7',
    text: '#2b2823',
    secondaryText: '#625d55',
    selection: 'rgba(43, 40, 35, 0.10)',
    codeBackground: '#f3f2ef',
    codeBorder: 'rgba(0, 0, 0, 0.10)',
    link: '#2563eb',
    quoteBar: '#d8d3c8',
  );

  static const _dark = _ThemeColors(
    background: '#1b1915',
    text: '#e7e1d6',
    secondaryText: '#b8b1a5',
    selection: 'rgba(231, 225, 214, 0.14)',
    codeBackground: '#24211c',
    codeBorder: 'rgba(255, 255, 255, 0.10)',
    link: '#7dd3fc',
    quoteBar: '#4a443b',
  );

  static const _sepia = _ThemeColors(
    background: '#f4ecd8',
    text: '#5b4636',
    secondaryText: '#7a6654',
    selection: 'rgba(91, 70, 54, 0.18)',
    codeBackground: '#ebe1c8',
    codeBorder: 'rgba(91, 70, 54, 0.15)',
    link: '#9a5b2c',
    quoteBar: '#d6c4a4',
  );

  static const _oled = _ThemeColors(
    background: '#000000',
    text: '#c9c7c2',
    secondaryText: '#999793',
    selection: 'rgba(201, 199, 194, 0.18)',
    codeBackground: '#111111',
    codeBorder: 'rgba(255, 255, 255, 0.12)',
    link: '#7dd3fc',
    quoteBar: '#3a3a3a',
  );

  static _ThemeColors _palette(
    ReaderThemeMode mode, {
    required bool systemDark,
  }) {
    return switch (mode) {
      ReaderThemeMode.system => systemDark ? _dark : _light,
      ReaderThemeMode.light => _light,
      ReaderThemeMode.dark => _dark,
      ReaderThemeMode.sepia => _sepia,
      ReaderThemeMode.oled => _oled,
    };
  }

  /// Whether the reader should render its text on a light or dark background.
  ///
  /// Kept separate from [_palette] because a theme can be visually dark while
  /// the reader still wants dark text, and vice versa.
  static bool readerIsDark(
    ReaderSettings settings, {
    required bool systemDark,
  }) {
    return switch (settings.themeMode) {
      ReaderThemeMode.system => systemDark,
      ReaderThemeMode.light => false,
      ReaderThemeMode.dark || ReaderThemeMode.oled => true,
      ReaderThemeMode.sepia => false,
    };
  }

  /// The palette [settings] resolves to, exposed as hex so UI that previews
  /// the reader can paint with exactly the colors the stylesheet applies.
  ///
  /// Kept here so a preview can never drift from the document: the appearance
  /// sheet shows the same values [getCss] embeds.
  static ({String background, String text, String secondaryText, String link})
  previewColors(ReaderSettings settings, {required bool systemDark}) {
    final colors = _palette(settings.themeMode, systemDark: systemDark);
    return (
      background: colors.background,
      text: colors.text,
      secondaryText: colors.secondaryText,
      link: colors.link,
    );
  }

  /// Converts a hex color string like `#fbfaf7` or `#1b1915` to a [Color].
  ///
  /// Only six- and eight-digit values are accepted. A malformed palette value
  /// falls back to opaque white rather than to a transparent color, which
  /// would leave the WebView showing whatever was behind it.
  static Color hexToColor(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length != 6 && clean.length != 8) return const Color(0xFFFFFFFF);

    final value = int.tryParse(clean, radix: 16);
    if (value == null) return const Color(0xFFFFFFFF);

    return clean.length == 6 ? Color(0xFF000000 | value) : Color(value);
  }

  // ---------------------------------------------------------------------------
  // Host mode and code colors
  // ---------------------------------------------------------------------------

  /// Tells the host page which mode the reader is in, then repairs any code
  /// color the page cannot fix on its own.
  ///
  /// Two separate problems surface once the reader replaces the page's own
  /// surface, and both need script rather than CSS:
  ///
  /// * A site that ships a light and a dark code palette gates the dark one
  ///   behind a switch on the root element -- a `dark` class, or a
  ///   `data-theme`-style attribute. The reader only ever set `color-scheme`,
  ///   which such sites ignore, so the page kept rendering its light palette.
  ///   The reader then painted its dark code surface behind near-black tokens,
  ///   which is unreadable.
  /// * A site that ships a single palette has no dark variant to switch to, so
  ///   its tokens stay tuned for the original surface no matter what the host is
  ///   told. This is the common case for Shiki, Pygments and Prism output.
  ///
  /// So the reader claims the switches sites use to advertise a dark UI, and
  /// then applies a contrast floor to code token spans. A token that already
  /// reads against the code surface keeps its color, so real syntax
  /// highlighting survives; only a genuinely illegible one is rewritten. An
  /// earlier version of this rule left every token alone, which meant a
  /// mismatched palette was the reader's problem to solve with a blanket
  /// `color` override -- and that in turn throws the highlighting away.
  ///
  /// The script carries no palette of its own. It reads the reader's
  /// `color-scheme` and each code surface's computed background, so one source
  /// serves every theme and a theme change is picked up by the next run.
  static const String hostModeSyncJs = '''
(function () {
  'use strict';

  // When this runs from the early injector there may be no document root yet.
  // The full script runs again on load, once the root is guaranteed to exist.
  if (!document.documentElement) return;

  /*
   * The legibility floor for a code token, as a contrast ratio. Kept in step
   * with the palette: a token below this against the code surface is not worth
   * preserving as syntax highlighting, and one above it is left alone.
   */
  var MIN_CONTRAST = 3;

  /* Coalesces the burst of mutations a single page load produces. */
  var DEBOUNCE = 200;

  /* Marks spans this script repainted, and the color they carried before. */
  var MARK = 'data-freedium-code-color';
  var SAVED = 'data-freedium-code-saved';

  /* The switches sites use to advertise a dark UI. */
  var DARK_CLASSES = ['dark', 'dark-mode'];
  var DARK_ATTRIBUTES = ['data-theme', 'data-color-mode'];

  /*
   * The stylesheet is re-injected on every settings change, and this script
   * installs observers. The flag keeps one set of them alive per document
   * while still letting every run re-apply the current theme.
   */
  var INSTALLED = '__freediumReaderSync';

  var timer = 0;
  var running = false;

  function parseColor(value) {
    /*
     * Only rgb() and rgba() are accepted. A color this cannot read is skipped
     * rather than guessed at, because a wrong guess would rewrite good
     * highlighting.
     */
    if (!value || value.indexOf('rgb') !== 0) return null;

    var parts = value.match(/[0-9.]+/g);
    if (!parts || parts.length < 3) return null;

    return {
      r: parseFloat(parts[0]),
      g: parseFloat(parts[1]),
      b: parseFloat(parts[2]),
      a: parts.length > 3 ? parseFloat(parts[3]) : 1
    };
  }

  /* Resolves a translucent surface against what shows through it. */
  function flatten(color, behind) {
    if (color.a >= 1) return color;

    return {
      r: color.r * color.a + behind.r * (1 - color.a),
      g: color.g * color.a + behind.g * (1 - color.a),
      b: color.b * color.a + behind.b * (1 - color.a),
      a: 1
    };
  }

  function channel(value) {
    var v = value / 255;
    return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
  }

  function luminance(color) {
    return (
      0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b)
    );
  }

  function contrast(a, b) {
    var la = luminance(a);
    var lb = luminance(b);

    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
  }

  function isHidden(node) {
    while (node && node.nodeType === 1) {
      var style = getComputedStyle(node);
      if (style.display === 'none' || style.visibility === 'hidden') {
        return true;
      }

      node = node.parentElement;
    }

    return false;
  }

  function insidePre(node) {
    var parent = node.parentNode;

    while (parent && parent.nodeType === 1) {
      if (parent.nodeName === 'PRE') return true;
      parent = parent.parentNode;
    }

    return false;
  }

  /*
   * Puts back the colors saved by a previous run, so a theme change is
   * measured against the host's real palette rather than against a color this
   * script chose the last time round.
   */
  function restore() {
    var marked = document.querySelectorAll('[' + MARK + ']');

    for (var i = 0; i < marked.length; i++) {
      var el = marked[i];
      var saved = el.getAttribute(SAVED) || '';

      if (saved) {
        el.style.setProperty('color', saved, 'important');
      } else {
        el.style.removeProperty('color');
      }

      el.removeAttribute(SAVED);
      el.removeAttribute(MARK);
    }
  }

  function repairCodeColors() {
    restore();

    var blocks = document.querySelectorAll('pre, code');
    if (!blocks.length) return;

    /*
     * Inline code sits on a translucent surface, so it can only be judged once
     * that surface is resolved over the page behind it.
     */
    var page =
      parseColor(getComputedStyle(document.documentElement).backgroundColor) ||
      { r: 255, g: 255, b: 255, a: 1 };

    var pending = [];
    var lumCache = {};
    var i, j, node, style, spans, span, token, surface, fallback, keep, replace;
    var fallbackValue, tokenValue;

    function cachedLuminance(key, color) {
      if (lumCache[key] !== undefined) return lumCache[key];
      var l = luminance(color);
      lumCache[key] = l;
      return l;
    }

    function fastContrast(aKey, a, bKey, b) {
      var la = cachedLuminance(aKey, a);
      var lb = cachedLuminance(bKey, b);
      return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
    }

    /*
     * Read first and write second. Reading a computed style flushes layout and
     * setting a style invalidates it, so measuring and repainting in the same
     * pass would re-layout once per token in the block.
     */
    for (i = 0; i < blocks.length; i++) {
      node = blocks[i];

      /* Code inside a block is styled by that block, not by itself. */
      if (node.nodeName === 'CODE' && insidePre(node)) continue;
      if (isHidden(node)) continue;

      style = getComputedStyle(node);
      surface = parseColor(style.backgroundColor);

      /*
       * The code element's own color is the reader's code foreground, since the
       * reader forces it. It is both the yardstick a token is measured against
       * and the value an unreadable token is rewritten to, which keeps the
       * repair consistent with the active theme without carrying a palette.
       */
      fallbackValue = style.color;
      fallback = parseColor(fallbackValue);

      if (!surface || !fallback) continue;

      surface = flatten(surface, page);
      var surfaceKey =
        Math.round(surface.r) + ',' + Math.round(surface.g) + ',' + Math.round(surface.b);
      replace = fastContrast(fallbackValue, fallback, surfaceKey, surface);

      spans = node.querySelectorAll('span');
      for (j = 0; j < spans.length; j++) {
        span = spans[j];

        style = getComputedStyle(span);
        if (style.display === 'none' || style.visibility === 'hidden') continue;

        tokenValue = style.color;
        if (tokenValue === fallbackValue) continue;

        token = parseColor(tokenValue);
        if (!token) continue;

        keep = fastContrast(tokenValue, token, surfaceKey, surface);

        /*
         * A palette that already reads is left alone. This is a legibility
         * floor, not a licence to restyle every highlighter on the web.
         */
        if (keep >= MIN_CONTRAST || replace <= keep) continue;

        pending.push({
          element: span,
          saved: span.style.getPropertyValue('color'),
          value: fallbackValue
        });
      }
    }

    for (i = 0; i < pending.length; i++) {
      pending[i].element.setAttribute(SAVED, pending[i].saved);
      pending[i].element.setAttribute(MARK, '');
      pending[i].element.style.setProperty(
        'color',
        pending[i].value,
        'important'
      );
    }
  }

  function readerIsDark() {
    var scheme = (
      getComputedStyle(document.documentElement).colorScheme || ''
    ).toLowerCase();

    if (scheme.indexOf('dark') !== -1) return true;
    if (scheme.indexOf('light') !== -1) return false;

    /* Only reached if the stylesheet has not been applied yet. */
    return !!(
      window.matchMedia &&
      window.matchMedia('(prefers-color-scheme: dark)').matches
    );
  }

  function syncHostMode() {
    var dark = readerIsDark();
    var scheme = dark ? 'dark' : 'light';
    var root = document.documentElement;
    var i, name, present;

    for (i = 0; i < DARK_CLASSES.length; i++) {
      name = DARK_CLASSES[i];
      present = root.classList.contains(name);

      if (dark && !present) root.classList.add(name);
      else if (!dark && present) root.classList.remove(name);
    }

    for (i = 0; i < DARK_ATTRIBUTES.length; i++) {
      name = DARK_ATTRIBUTES[i];

      if (root.getAttribute(name) !== scheme) {
        root.setAttribute(name, scheme);
      }
    }

    /*
     * Theme watchers write this inline, where it outranks any stylesheet rule,
     * so the reader has to claim it too or the page decides the mode again.
     */
    if (root.style.colorScheme !== scheme) {
      root.style.colorScheme = scheme;
    }
  }

  function hostModeDrifted() {
    var dark = readerIsDark();
    var scheme = dark ? 'dark' : 'light';
    var root = document.documentElement;
    var i;

    for (i = 0; i < DARK_CLASSES.length; i++) {
      if (root.classList.contains(DARK_CLASSES[i]) !== dark) return true;
    }

    for (i = 0; i < DARK_ATTRIBUTES.length; i++) {
      if (root.getAttribute(DARK_ATTRIBUTES[i]) !== scheme) return true;
    }

    return root.style.colorScheme !== scheme;
  }

  function apply() {
    timer = 0;
    if (running) return;

    running = true;

    try {
      syncHostMode();
      repairCodeColors();
    } catch (err) {
      /* A reader must never take the page down with it. */
    }

    running = false;
  }

  function schedule() {
    if (timer) clearTimeout(timer);
    timer = setTimeout(apply, DEBOUNCE);
  }

  /*
   * Runs after the stylesheet has been appended, so `color-scheme` is already
   * readable and an explicit theme is never second-guessed by the platform.
   */
  apply();

  if (window[INSTALLED]) return;
  window[INSTALLED] = true;

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', schedule);
  }

  window.addEventListener('load', schedule);

  /*
   * Only the root element's own attributes are watched, and only so a theme
   * watcher cannot take the page's mode back after the reader set it.
   *
   * Deliberately not a `subtree` observer. Code blocks do arrive after load —
   * rendered lazily, or restored from the back/forward cache — and repairing
   * them was the reason this used to watch the whole document. But that made
   * the reader a participant in page load: a `subtree` observer fires on every
   * mutation, and this callback's `querySelector` plus the style reads in
   * repairCodeColors turn each one into a layout flush, so on a page that is
   * still hydrating the main thread is saturated and a scroll gesture never
   * gets processed. The reader appeared not to scroll at all until the page was
   * reloaded and stopped mutating.
   *
   * Late code is repaired by the reader instead: [injectCssScript] runs again on
   * load and on every settings change, and each run calls `apply()` above.
   */
  if (window.MutationObserver) {
    new MutationObserver(function () {
      if (hostModeDrifted()) schedule();
    }).observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['class', 'style'].concat(DARK_ATTRIBUTES)
    });
  }
})();
''';

  // ---------------------------------------------------------------------------
  // Early CSS
  // ---------------------------------------------------------------------------

  /// Injects the reader stylesheet at document start.
  ///
  /// Applied before the first paint so a light-themed user never sees a white
  /// flash on a dark background. The result is temporary: [injectCssScript]
  /// deletes it once the page is interactive.
  static String earlyStyleInjector({
    required ReaderSettings settings,
    required bool systemDark,
  }) {
    final css = getCss(settings: settings, systemDark: systemDark);

    return '''
(function() {
  var id = ${jsonEncode(_earlyCssId)};
  var finalId = ${jsonEncode(customCssId)};
  var css = ${jsonEncode(css)};
  var tries = 0;

  function apply() {
    // The high-level WebView plugin has no document-start hook, so this can
    // run before the document has a root at all. Retry briefly instead of
    // losing the stylesheet to a swallowed exception.
    var root = document.head || document.documentElement;
    if (!root) return false;
    // Never re-add the temporary sheet after the final stylesheet landed.
    if (document.getElementById(finalId) || document.getElementById(id)) {
      return true;
    }

    try {
      var style = document.createElement('style');
      style.id = id;
      style.textContent = css;
      root.appendChild(style);
    } catch (e) {}
    return true;
  }

  if (window.__freediumEarlyTimer) {
    clearInterval(window.__freediumEarlyTimer);
    window.__freediumEarlyTimer = 0;
  }

  if (!apply()) {
    window.__freediumEarlyTimer = setInterval(function () {
      if (apply() || ++tries > 100) {
        clearInterval(window.__freediumEarlyTimer);
        window.__freediumEarlyTimer = 0;
      }
    }, 10);
  }
})();
$hostModeSyncJs
''';
  }

  /// Everything the WebView must run as soon as a document starts loading.
  ///
  /// The early stylesheet prevents a theme flash; the popup guard stops
  /// `window.open` before it can reach the platform. [injectCssScript] removes
  /// the temporary stylesheet and re-applies the real one on load.
  static String startupScript({
    required ReaderSettings settings,
    required bool systemDark,
  }) =>
      '${earlyStyleInjector(settings: settings, systemDark: systemDark)}\n'
      '$popupBlockingJs';

  // ---------------------------------------------------------------------------
  // Popup handling
  // ---------------------------------------------------------------------------

  /// Stops a page from opening a window before the platform is asked.
  ///
  /// This is the popup script's only job now. The view already suppresses
  /// alert/confirm/prompt through its platform dialog handlers, and the
  /// stylesheet already hides overlay markup, so a script that duplicated
  /// either would be pure overhead on every page load. What only a script can
  /// do is keep the request from ever reaching the WebView: the official
  /// plugin enables `supportMultipleWindows`, so `window.open` and
  /// `target="_blank"` clicks would otherwise be auto-accepted by
  /// `onCreateWindow`, whose first load can end up navigating this very
  /// WebView to the popup's URL.
  static const String popupBlockingJs = '''
(function () {
  'use strict';

  var INSTALLED = '__freediumPopupGuard';
  if (window[INSTALLED]) return;
  window[INSTALLED] = true;

  function closest(el, selector) {
    // Click targets can be text nodes (e.g. inside an <a>); start from the
    // nearest element so link detection never silently misses a tap.
    if (el && el.nodeType !== 1) el = el.parentElement;

    while (el && el.nodeType === 1) {
      if (el.matches && el.matches(selector)) {
        return el;
      }

      el = el.parentElement;
    }

    return null;
  }

  function isNewWindowTarget(target) {
    var t = (target || '').toLowerCase();
    return t !== '' && t !== '_self' && t !== '_parent' && t !== '_top';
  }

  try {
    Object.defineProperty(window, 'open', {
      value: function () {
        return null;
      },
      configurable: true,
      writable: false
    });
  } catch (err) {}

  document.addEventListener(
    'click',
    function (event) {
      var link = closest(event.target, 'a');
      if (!link) return;

      var href = link.href || link.getAttribute('href') || '';
      var base = document.querySelector('base[target]');
      var effectiveTarget = link.getAttribute('target') || (base ? base.getAttribute('target') : '');

      if (isNewWindowTarget(effectiveTarget)) {
        // Prevent onCreateWindow popups, then navigate in the same frame so
        // the WebView delegate can open the link in the in-app browser.
        event.preventDefault();
        event.stopImmediatePropagation();
        if (/^(https?:|mailto:|tel:|sms:)/i.test(href)) {
          window.location.assign(href);
        }
      }
    },
    true,
  );
})();
''';

  // ---------------------------------------------------------------------------
  // Metadata
  // ---------------------------------------------------------------------------

  /// Reads article metadata out of the loaded document.
  ///
  /// Returns a JSON string (not an object) so the result survives
  /// `runJavaScriptReturningResult`, which hands back a string rather than a
  /// structured value.
  static const String extractMetaJs = r'''
(function() {
  function meta(selector) {
    var el = document.querySelector(selector);

    return el
      ? (el.content || el.textContent || '').trim()
      : '';
  }

  function pick(selectors) {
    for (var i = 0; i < selectors.length; i++) {
      var value = meta(selectors[i]);

      if (value) {
        return value;
      }
    }

    return '';
  }

  var title = pick([
    'meta[property="og:title"]',
    'meta[name="twitter:title"]',
    'meta[name="title"]'
  ]) || document.title || '';

  /*
   * The mirror wraps the publisher's title in its own document title
   * ("Story - Freedium"), so a fallback to document.title would show that
   * suffix in the library and in the delete dialog.
   */
  title = (title || '').replace(/\s*[|\u2013\u2014-]\s*Freedium(\s+(?:Web|Mirror))?\s*$/i, '').trim();

  var author = pick([
    'meta[name="author"]',
    'meta[name="twitter:creator"]',
    'meta[property="article:author"]'
  ]);

  if (
    author &&
    author.indexOf('?source=') !== -1
  ) {
    author = author.split('?source=')[0];
  }

  var publication = pick([
    'meta[property="og:site_name"]',
    'meta[name="twitter:site"]'
  ]);

  var publishedAt = pick([
    'meta[property="article:published_time"]',
    'meta[itemprop="datePublished"]',
    'meta[name="date"]'
  ]);

  var article =
    document.querySelector('article') ||
    document.querySelector('main') ||
    document.body;

  var text = article
    ? article.innerText || article.textContent || ''
    : '';

  var words = text
    .trim()
    .split(/\s+/)
    .filter(function(w) {
      return w.length > 0;
    })
    .length;

  var imageUrl = pick([
    'meta[property="og:image:secure_url"]',
    'meta[property="og:image"]',
    'meta[name="twitter:image:src"]',
    'meta[name="twitter:image"]'
  ]);

  function resolveHttpUrl(raw) {
    if (!raw) return '';
    try {
      var parsed = new URL(raw.trim(), document.baseURI);
      return (parsed.protocol === 'http:' || parsed.protocol === 'https:')
        ? parsed.href
        : '';
    } catch (err) {
      return '';
    }
  }

  function looksSmallOrDecorative(img, src) {
    if (!src || /^data:|^blob:/i.test(src)) return true;
    var cls = (img.className && img.className.toString) ? img.className.toString() : '';
    if (/rounded-full|avatar|favicon|logo|emoji/i.test(cls + ' ' + src)) return true;
    if (/\/(?:fit\/c\/|resize:fill[:\/])(?:[1-9]\d?|1[01]\d)\b/i.test(src)) return true;
    var attrW = parseInt(img.getAttribute('width') || '', 10);
    var attrH = parseInt(img.getAttribute('height') || '', 10);
    if ((attrW > 0 && attrW < 120) || (attrH > 0 && attrH < 120)) return true;
    var rect = img.getBoundingClientRect ? img.getBoundingClientRect() : null;
    if (rect && rect.width > 0 && rect.height > 0 && (rect.width < 120 || rect.height < 80)) {
      return true;
    }
    return false;
  }

  imageUrl = resolveHttpUrl(imageUrl);
  if (!imageUrl && article) {
    var imgs = article.querySelectorAll('img');
    for (var i = 0; i < imgs.length; i++) {
      var img = imgs[i];
      var candidate =
        img.currentSrc ||
        img.getAttribute('src') ||
        img.getAttribute('data-src') ||
        img.getAttribute('data-original') ||
        img.getAttribute('data-lazy-src') ||
        '';
      if (looksSmallOrDecorative(img, candidate)) continue;
      var resolved = resolveHttpUrl(candidate);
      if (resolved) {
        imageUrl = resolved;
        break;
      }
    }
  }

  return JSON.stringify({
    title: title,
    author: author,
    publication: publication,
    publishedAt: publishedAt,
    wordCount: words,
    imageUrl: imageUrl
  });
})();
''';

  // ---------------------------------------------------------------------------
  // Offline capture
  // ---------------------------------------------------------------------------

  /// Clones the article's markup for the offline cache.
  ///
  /// Scripts, styles and the reader's own injected stylesheet are removed: none
  /// of them are content, the reader re-applies its own styling when the cached
  /// copy is rendered, and a page's own stylesheet is what makes its raw
  /// markup unreadable in the first place. Images are kept so an article that
  /// is re-read with a connection still shows its figures; without one they
  /// simply fail to load.
  ///
  /// Returns a JSON string (not an object) so the result survives
  /// `runJavaScriptReturningResult`, which hands back a string rather than a
  /// structured value.
  static const String extractArticleHtmlJs = '''
(function() {
  var root =
    document.querySelector('article') ||
    document.querySelector('main') ||
    document.body;

  if (!root) return JSON.stringify({ html: '', found: false });

  var clone = root.cloneNode(true);

  var unwanted = clone.querySelectorAll(
    'script, style, noscript, link, iframe[src*="javascript"], ' +
      '#custom-reader-style, #freedium-early-flash-prevention, ' +
      '#freedium-read-progress'
  );

  for (var i = 0; i < unwanted.length; i++) {
    if (unwanted[i].parentNode) unwanted[i].parentNode.removeChild(unwanted[i]);
  }

  return JSON.stringify({ html: clone.outerHTML, found: true });
})();
''';

  // ---------------------------------------------------------------------------
  // CSS
  // ---------------------------------------------------------------------------

  /// Applies the reader stylesheet to the loaded document.
  ///
  /// The sheet is written into one `<style>` element that is created the first
  /// time and then updated in place. This script runs on every page-finished
  /// callback and on every settings change, so an unchanged stylesheet is left
  /// untouched and the style engine never re-parses it for nothing. The early
  /// flash-prevention sheet is removed once the real one is in place, so the
  /// document never holds two copies.
  ///
  /// The script reports what happened rather than swallowing it: `'ok'` when
  /// the sheet is current, `'retry'` when the document has no root yet (the
  /// reader tries again), `'error'` when the document refused the write (the
  /// reader logs it).
  ///
  /// [css] is JSON-encoded rather than interpolated into a template literal, so
  /// a backtick, `${…}` or a line separator in the generated stylesheet can
  /// never break out into executable JavaScript.
  static String injectCssScript(String css) {
    return '''
(function() {
  var status = 'ok';
  try {
    var root = document.head || document.documentElement;
    if (!root) {
      status = 'retry';
    } else {
      if (window.__freediumEarlyTimer) {
        clearInterval(window.__freediumEarlyTimer);
        window.__freediumEarlyTimer = 0;
      }

      var early = document.getElementById(${jsonEncode(_earlyCssId)});
      if (early) early.remove();

      var style = document.getElementById(${jsonEncode(customCssId)});
      var hadStyle = !!style;
      if (!style) {
        style = document.createElement('style');
        style.id = ${jsonEncode(customCssId)};
        root.appendChild(style);
      }

      var nextCss = ${jsonEncode(css)};
      if (style.textContent !== nextCss) {
        style.textContent = nextCss;

        // Only force a synchronous reflow on first insert so theme and
        // font-size slider drags stay free of forced layout flushes.
        if (!hadStyle && document.body) void document.body.offsetHeight;
      }
    }
  } catch (e) {
    status = 'error';
  }

  // Promote lazy-loaded images whose real URL lives in a data-* attribute so
  // figures render even when the mirror strips or delays the host lazy-loader.
  // Runs once per document so font-size/theme tweaks stay instant.
  if (status === 'ok' && !window.__freediumImagesFixed) {
    window.__freediumImagesFixed = true;
    try {
      var imgs = document.querySelectorAll('img');
      for (var i = 0; i < imgs.length; i++) {
        var img = imgs[i];
        var src = img.getAttribute('src') || '';
        var realSrc =
          img.getAttribute('data-src') ||
          img.getAttribute('data-original') ||
          img.getAttribute('data-lazy-src') ||
          '';
        var realSrcset = img.getAttribute('data-srcset') || '';
        if (realSrc && (!src || src.indexOf('data:image/') === 0)) {
          img.setAttribute('src', realSrc);
        }
        if (realSrcset && !img.getAttribute('srcset')) {
          img.setAttribute('srcset', realSrcset);
        }
        if (img.getAttribute('loading') === 'lazy') {
          img.setAttribute('loading', 'eager');
        }
      }
    } catch (e) {}
  }

  // GPU-composited reading progress bar driven by a passive scroll listener
  // and requestAnimationFrame so it never triggers layout or Dart IPC.
  if (status === 'ok' && !window.__freediumReadProgress && document.body) {
    window.__freediumReadProgress = true;
    try {
      var bar = document.getElementById('freedium-read-progress');
      if (!bar) {
        bar = document.createElement('div');
        bar.id = 'freedium-read-progress';
        bar.setAttribute('aria-hidden', 'true');
        document.body.appendChild(bar);
      }

      var rafId = 0;
      function updateProgress() {
        rafId = 0;
        var doc = document.documentElement;
        var maxScroll = Math.max(doc.scrollHeight - window.innerHeight, 0);
        var ratio = maxScroll > 0 ? Math.min(Math.max(window.scrollY / maxScroll, 0), 1) : 0;
        bar.style.transform = 'scaleX(' + ratio.toFixed(4) + ')';
      }

      function onScroll() {
        if (!rafId) rafId = window.requestAnimationFrame(updateProgress);
      }

      window.addEventListener('scroll', onScroll, { passive: true });
      window.addEventListener('resize', onScroll, { passive: true });
      updateProgress();
    } catch (e) {}
  }

  // Host pages such as Medium cancel touchmove to drive their own gestures,
  // which also cancels the WebView's native scroll. A capture-phase listener
  // runs before theirs; stopping propagation there keeps the default scroll.
  // The flag keeps repeated injections (theme changes) from stacking listeners.
  if (!window.__freediumTouchScroll) {
    window.__freediumTouchScroll = true;
    document.addEventListener('touchmove', function (event) {
      event.stopImmediatePropagation();
    }, { capture: true, passive: true });
  }

  if (status !== 'retry') {
$hostModeSyncJs
  }

  return status;
})();
''';
  }

  /// Builds the reader stylesheet for [settings].
  ///
  /// The generated CSS is a reset plus a small set of typographic rules: the
  /// reader removes the host page's layout chrome, so it also has to supply the
  /// rhythm (spacing, line height, heading scale) that chrome used to provide.
  static String getCss({
    required ReaderSettings settings,
    required bool systemDark,
  }) {
    final colors = _palette(settings.themeMode, systemDark: systemDark);
    final isDark = readerIsDark(settings, systemDark: systemDark);
    const m = _metrics;

    // The site may name a font the device does not have, so a chosen family is
    // always followed by a real fallback stack instead of being trusted alone.
    //
    // `fontFamily` is persisted as JSON and read back out of the database, so
    // it is treated as untrusted input here: anything that is not a plausible
    // family name is dropped rather than pasted into the stylesheet.
    // `System` is a sentinel meaning "whatever the device uses", not a family
    // name, so it must not be emitted as one.
    final family = settings.isSystemFont
        ? ''
        : _safeFontFamily(settings.fontFamily);
    final fontFamily = family.isEmpty ? '' : _fontFace(family);

    // Belt and braces for the same reason: a corrupted value must not be able
    // to push body text to an unreadable size.
    final fontSize = settings.fontSize.clamp(
      ReaderSettings.kMinFontSize,
      ReaderSettings.kMaxFontSize,
    );

    return '''
      /* ============================================================
         Theme
         ============================================================ */

      :root {
        /*
         * `!important` because hostModeSyncJs reads this value to decide which
         * dark palette to ask the page for. A page that also sets
         * `color-scheme` would otherwise win the tie and take the mode back.
         */
        color-scheme: ${isDark ? 'dark' : 'light'} !important;
      }

      html {
        background: ${colors.background} !important;
        color: ${colors.text} !important;

        -webkit-text-size-adjust: 100% !important;

        /*
         * `anywhere` is the only value that reliably breaks a long URL in
         * narrow text, which is the single most common overflow source in
         * article bodies.
         */
        overflow-wrap: anywhere !important;
        word-break: break-word !important;

        /*
         * The root has to be the thing that scrolls, and the only way to
         * guarantee that is to take the decision away from the host page.
         *
         * The mirror serves the publisher's real desktop layout, whose shell
         * pins `html`/`body` to the height of the viewport and hides the
         * overflow, then scrolls an inner container instead. A document pinned
         * to the viewport is exactly `viewport` tall, so there is nothing for a
         * drag to move: the article is present, taller than the screen, and
         * the page will not scroll no matter how far the reader pulls. Only
         * `min-height` is set above, so nothing overrode the host's `height`
         * and the pin survived.
         */
        height: auto !important;
        overflow: visible !important;
        position: static !important;
      }

      body {
        margin: 0 !important;
        padding: ${m.gutter}px !important;

        width: 100% !important;
        max-width: 100% !important;
        min-height: 100vh !important;

        /* The counterpart of the root rule above: the same pin, one level down. */
        height: auto !important;
        max-height: none !important;
        overflow: visible !important;
        position: static !important;

        box-sizing: border-box !important;

        background: ${colors.background} !important;
        color: ${colors.text} !important;

        font-size: ${fontSize}px !important;
        line-height: ${m.lineHeight} !important;

        -webkit-font-smoothing: antialiased !important;
        -moz-osx-font-smoothing: grayscale !important;

        /* Keep overscroll from revealing the white page behind the reader. */
        overscroll-behavior-y: none !important;

        $fontFamily
      }

      html,
      body {
        min-height: 100% !important;
      }

      body > div[style*="display: contents"] {
        display: block !important;
      }

      body > div[style*="display: contents"] > div {
        min-height: 0 !important;
      }

      /* ============================================================
         Main layout
         ============================================================ */

      main {
        width: 100% !important;
        max-width: none !important;
        min-height: 0 !important;

        margin: 0 auto !important;
        padding: 0 !important;

        color: ${colors.text} !important;
      }

      article {
        width: 100% !important;
        max-width: 70ch !important;
        min-height: 0 !important;

        margin-left: auto !important;
        margin-right: auto !important;

        padding: 0 !important;

        overflow: visible !important;

        background: transparent !important;
        color: ${colors.text} !important;

        border: 0 !important;
        border-radius: 0 !important;
        box-shadow: none !important;

        /* The article is a page, not a panel: a pinned height here is the same
         * dead end as one on the root, one level in. */
        height: auto !important;
        max-height: none !important;
      }

      /*
       * The host shell's scroll container, unwound.
       *
       * Matched on the inline style it pins itself with, and scoped to the
       * article: a rule that reset every descendant would flatten the code
       * blocks and figures the reader does want laid out as they are, and a rule
       * that guessed at `overflow` in general would do the same.
       */
      article div[style*="100vh"],
      article div[style*="100%"],
      article main[style*="100vh"],
      article main[style*="100%"],
      article section[style*="100vh"],
      article section[style*="100%"] {
        height: auto !important;
        max-height: none !important;
        overflow: visible !important;
      }

      article .prose {
        max-width: none !important;
        padding: 0 !important;

        background: transparent !important;
        color: ${colors.text} !important;
      }

      /* ============================================================
         Article text
         ============================================================ */

      article,
      article :not(pre, pre *, code, code *):is(header, .prose, div, p, li, blockquote, strong, em, figcaption) {
        color: ${colors.text} !important;
      }

      article :is(small, .text-sm, .text-xs) {
        color: ${colors.secondaryText} !important;
      }

      /* ============================================================
         Rhythm
         ============================================================ */

      /*
       * The host page's own margins are tuned for its layout, which the reader
       * has already removed, so vertical rhythm is re-established here.
       */
      article > * + *,
      article .prose > * + * {
        margin-top: ${m.paragraphSpacing}em !important;
      }

      article > header > * + * {
        margin-top: ${m.paragraphSpacing * 0.5}em !important;
      }

      p {
        margin-bottom: 0 !important;

        /* Avoid a single-word last line. Ignored where unsupported. */
        text-wrap: pretty !important;
      }

      /* ============================================================
         Headings
         ============================================================ */

      article :is(h1, h2, h3, h4, h5, h6, .prose h1, .prose h2, .prose h3, .prose h4, .prose h5, .prose h6) {
        color: ${colors.text} !important;
        line-height: ${m.headingLineHeight} !important;
        font-weight: 700 !important;
        letter-spacing: -0.01em !important;
        text-wrap: balance !important;
        margin-bottom: 0 !important;
      }

      article :is(h1, .prose h1) { font-size: 1.75em !important; }
      article :is(h2, .prose h2) { font-size: 1.4em !important; }
      article :is(h3, .prose h3) { font-size: 1.2em !important; }
      article :is(h4, h5, h6, .prose h4, .prose h5, .prose h6) { font-size: 1em !important; }

      /* ============================================================
         Blockquotes
         ============================================================ */

      article :is(blockquote, .prose blockquote, > div > blockquote) {
        margin-top: ${m.paragraphSpacing}em !important;
        margin-bottom: 0 !important;
        padding: 0.1em 0 0.1em ${m.quoteIndent}em !important;
        border: 0 !important;
        border-left: 3px solid ${colors.quoteBar} !important;
        border-radius: 0 !important;
        background: transparent !important;
        color: ${colors.secondaryText} !important;
      }

      article :is(blockquote p, .prose blockquote p) {
        color: inherit !important;
      }

      /* ============================================================
         Lists
         ============================================================ */

      article :is(ul, ol, .prose ul, .prose ol) {
        margin-top: ${m.paragraphSpacing}em !important;
        margin-bottom: 0 !important;
        padding-left: ${m.listIndent}em !important;
      }

      article :is(ul, .prose ul) {
        list-style: disc !important;
      }

      article :is(ol, .prose ol) {
        list-style: decimal !important;
      }

      article :is(li::marker, .prose li::marker) {
        color: ${colors.secondaryText} !important;
      }

      /* ============================================================
         Links
         ============================================================ */

      article :is(a, .prose a) {
        color: ${colors.link} !important;
        text-decoration: underline !important;
        text-underline-offset: 2px !important;
        text-decoration-thickness: from-font !important;
      }

      /* Keep bold, italic, and inline spans inside links in link color. */
      article :is(a, .prose a) :not(pre, pre *, code, code *) {
        color: inherit !important;
      }

      /* ============================================================
         Selection
         ============================================================ */

      /* ============================================================
         Reading progress bar
         ============================================================ */

      #freedium-read-progress {
        position: fixed !important;
        top: 0 !important;
        left: 0 !important;
        width: 100% !important;
        height: 2px !important;
        background: ${colors.link} !important;
        opacity: 0.72 !important;
        transform-origin: left center !important;
        transform: scaleX(0);
        will-change: transform !important;
        pointer-events: none !important;
        z-index: 2147483647 !important;
      }

      /* ============================================================
         Selection & inline semantics
         ============================================================ */

      ::selection {
        background: ${colors.selection} !important;
      }

      article mark {
        background: ${isDark ? 'rgba(250, 204, 21, 0.22)' : 'rgba(250, 204, 21, 0.35)'} !important;
        color: ${colors.text} !important;
        padding: 0.05em 0.2em !important;
        border-radius: 3px !important;
      }

      article sup,
      article sub {
        line-height: 0 !important;
      }

      article kbd {
        display: inline !important;
        padding: 0.1em 0.38em !important;
        font-size: 0.85em !important;
        background: ${colors.codeBackground} !important;
        color: ${colors.text} !important;
        border: 1px solid ${colors.codeBorder} !important;
        border-radius: 4px !important;
      }

      article hr {
        border: 0 !important;
        border-top: 1px solid ${colors.quoteBar} !important;
        margin: ${m.paragraphSpacing * 1.8}em auto !important;
        width: 45% !important;
      }

      /* ============================================================
         Images / media
         ============================================================ */

      picture,
      img,
      video,
      iframe {
        max-width: 100% !important;
      }

      img,
      video {
        display: block !important;
        height: auto !important;
        margin-left: auto !important;
        margin-right: auto !important;
        border-radius: ${m.radiusSm}px !important;
      }

      figure {
        margin: ${m.paragraphSpacing}em 0 0 !important;
        contain: layout style !important;
      }

      figcaption {
        margin-top: ${m.paragraphSpacing * 0.5}em !important;
        color: ${colors.secondaryText} !important;
        font-size: 0.85em !important;
        text-align: center !important;
      }

      /* ============================================================
         INLINE CODE
         ============================================================ */

      article .prose :not(pre) > code,
      article code:not(pre code) {
        display: inline !important;
        -webkit-box-decoration-break: clone !important;
        box-decoration-break: clone !important;

        background: ${isDark ? 'rgba(255, 255, 255, 0.10)' : 'rgba(0, 0, 0, 0.06)'} !important;

        color: ${colors.text} !important;

        padding: 0.12em 0.35em !important;

        border-radius: ${m.radiusSm}em !important;

        border: 0 !important;

        font-size: 0.9em !important;
        font-weight: 500 !important;

        white-space: normal !important;
      }

      /* ============================================================
         CODE BLOCK
         ============================================================ */

      pre {
        width: 100% !important;
        max-width: 100% !important;

        box-sizing: border-box !important;

        overflow-x: auto !important;
        overflow-y: hidden !important;

        -webkit-overflow-scrolling: touch !important;

        margin: ${m.paragraphSpacing}em 0 0 !important;

        padding: ${m.codePadding}px !important;

        background: ${colors.codeBackground} !important;

        border: 1px solid ${colors.codeBorder} !important;

        border-radius: ${m.radiusMd}px !important;

        color: ${colors.text} !important;

        font-size: 0.9em !important;
        line-height: ${m.codeLineHeight} !important;

        /* Indentation has to survive a horizontal scroll. */
        tab-size: ${m.tabSize} !important;
      }

      /*
       * The code element inside a block must not add a second background,
       * border or padding.
       */
      pre > code,
      pre code {
        display: block !important;

        max-width: none !important;

        padding: 0 !important;

        margin: 0 !important;

        background: transparent !important;

        border: 0 !important;

        border-radius: 0 !important;

        font-size: inherit !important;

        line-height: inherit !important;

        white-space: pre !important;

        /*
         * Inherits from `pre` rather than forcing a color, so site syntax
         * highlighting on child spans stays intact.
         */
        color: inherit !important;
      }

      /*
       * Clear the background some highlighters paint on wrappers, but leave
       * their colors alone: those colors are the syntax highlighting, and a
       * blanket override here would throw it away. A palette that does not
       * read against this surface is repaired by hostModeSyncJs instead, which
       * can tell a mismatched token from a deliberately dim one.
       */
      pre span,
      pre div {
        background-color: transparent !important;
      }

      pre:has(button) {
        padding-top: 42px !important;
      }

      pre button {
        color: inherit !important;
        background-color: ${colors.codeBackground} !important;
        border: 1px solid ${colors.codeBorder} !important;
        border-radius: ${m.radiusSm}px !important;
      }

      /* ============================================================
         Syntax Highlighting (Colorful Code)
         ============================================================ */

      /* Keywords, storage, declarations */
      pre :is(.token.keyword, .hljs-keyword, .k, .kd, .kn, .kp, .kr, .kt, .token.tag, .hljs-tag) {
        color: ${isDark ? '#ff7b72' : '#cf222e'} !important;
        font-weight: 600 !important;
      }

      /* Strings, characters */
      pre :is(.token.string, .token.char, .hljs-string, .s, .s1, .s2, .sb, .sc) {
        color: ${isDark ? '#7ee787' : '#0a7037'} !important;
      }

      /* Functions, methods, class names, types */
      pre :is(.token.function, .token.class-name, .hljs-title, .hljs-function, .hljs-title.function_, .nf, .nc) {
        color: ${isDark ? '#d2a8ff' : '#8250df'} !important;
        font-weight: 500 !important;
      }

      /* Numbers, booleans, constants */
      pre :is(.token.number, .token.boolean, .token.constant, .hljs-number, .hljs-literal, .m, .mf, .mi, .kc) {
        color: ${isDark ? '#ffa657' : '#953800'} !important;
      }

      /* Comments */
      pre :is(.token.comment, .token.prolog, .token.doctype, .token.cdata, .hljs-comment, .c, .c1, .cm) {
        color: ${isDark ? '#8b949e' : '#6e7781'} !important;
        font-style: italic !important;
      }

      /* Built-ins, variables, properties */
      pre :is(.token.builtin, .token.variable, .token.property, .hljs-built_in, .hljs-variable, .nv, .na) {
        color: ${isDark ? '#79c0ff' : '#0550ae'} !important;
      }

      /* Attributes, selectors */
      pre :is(.token.attr-name, .token.selector, .hljs-attr, .hljs-attribute) {
        color: ${isDark ? '#a5d6ff' : '#116329'} !important;
      }

      /* Regular expressions, escape characters */
      pre :is(.token.regex, .token.important, .hljs-regexp) {
        color: ${isDark ? '#f0883e' : '#b35900'} !important;
      }

      /* Operators, punctuation */
      pre :is(.token.operator, .token.punctuation, .hljs-punctuation, .o, .p) {
        color: ${colors.secondaryText} !important;
      }

      /* ============================================================
         Tables
         ============================================================ */

      table {
        display: block !important;

        width: 100% !important;
        max-width: 100% !important;

        overflow-x: auto !important;
        -webkit-overflow-scrolling: touch !important;
        border-collapse: collapse !important;

        box-sizing: border-box !important;

        color: ${colors.text} !important;
      }

      tbody tr:nth-child(even) {
        background: ${isDark ? 'rgba(255, 255, 255, 0.03)' : 'rgba(0, 0, 0, 0.025)'} !important;
      }

      th,
      td {
        padding: ${m.radiusSm}em ${m.quoteIndent}em !important;
        border-bottom: 1px solid ${colors.codeBorder} !important;
      }

      th {
        color: ${colors.secondaryText} !important;
        font-weight: 600 !important;
        text-align: left !important;
      }

      /* ============================================================
         Site chrome
         ============================================================ */

      nav#header,
      .header-nav,
      footer,
      #progress,
      [role="banner"],
      [role="contentinfo"],
      section[aria-label*="Notifications"],
      [role="region"][aria-label*="Notifications"] {
        display: none !important;
      }

      /* ============================================================
         Article structure
         ============================================================ */

      article > header {
        padding: 0 0 ${m.paragraphSpacing}em !important;

        background: transparent !important;

        border: 0 !important;
      }

      article > div:not([data-nosnippet]) {
        padding: 0 !important;

        background: transparent !important;

        border: 0 !important;
      }

      article > div[data-nosnippet],
      article nav,
      article > section[aria-labelledby="toc-heading"] {
        display: none !important;
      }

      /* ============================================================
         Popups
         ============================================================ */

      [role="dialog"],
      [role="alertdialog"],
      [role="menu"],
      [data-dialog-content],
      [data-dialog-overlay],
      [data-drawer-content],
      [data-drawer-overlay],
      [data-dropdown-menu-content],
      [data-menu-content],
      [data-popover-content],
      [data-tooltip-content],
      [data-slot][data-slot\$="-overlay"],
      [data-sonner-toaster],
      [data-sonner-toast] {
        display: none !important;
      }

      /* ============================================================
         Accessibility
         ============================================================ */

      /*
       * The reader strips site chrome, so keyboard focus needs its own visible
       * ring. `:focus-visible` keeps it off mouse taps.
       */
      :focus-visible {
        outline: 2px solid ${colors.link} !important;
        outline-offset: 2px !important;
        border-radius: ${m.radiusSm}px !important;
      }

      /* ============================================================
         Image zoom
         ============================================================ */

      .image-zoom-figure,
      [data-zoom-src] {
        cursor: zoom-in !important;
      }

      /* ============================================================
         Overflow protection
         ============================================================ */

      pre,
      table,
      .overflow-x-auto {
        max-width: 100% !important;
      }

      pre,
      table {
        contain: layout style !important;
      }
      ${family.isEmpty ? '' : '''

      /* Keep code readable in monospace when a serif/sans body font is active. */
      pre,
      code,
      kbd,
      samp {
        font-family: ${_metrics.monoStack} !important;
      }
      '''}
    ''';
  }

  /// Emits a `font-family` declaration that survives a font the device lacks.
  static String _fontFace(String family) =>
      '''
          font-family: "$family", ${_metrics.fallbackStack} !important;
        ''';

  /// Reduces [family] to a value that is safe to paste into a stylesheet.
  ///
  /// Returns an empty string -- meaning "use the reader's system font" --
  /// whenever the value is empty, oversized, or contains anything other than
  /// characters that occur in real family names. A value is never partially
  /// repaired: silently rewriting `Merriweather"><script>` into a different
  /// font would hide a corrupt preference instead of discarding it.
  static String _safeFontFamily(String family) {
    if (family.isEmpty || family.length > _maxFontNameLength) return '';
    if (_unsafeFontChars.hasMatch(family)) return '';

    final trimmed = family.trim();

    return trimmed.isEmpty ? '' : trimmed;
  }

  /// Quotes, braces, semicolons, backslashes and comment markers would let a
  /// tampered preferences value inject arbitrary declarations.
  static final RegExp _unsafeFontChars = RegExp('[^A-Za-z0-9 -]');

  static const int _maxFontNameLength = 64;

  /// Typographic constants for the reader, so the stylesheet does not carry
  /// unexplained magic numbers.
  static const _ReaderMetrics _metrics = _ReaderMetrics();
}

class _ReaderMetrics {
  const _ReaderMetrics();

  /// Horizontal breathing room between the page edge and the article.
  final double gutter = 16;

  /// Body line height. Comfortable for long-form prose at any font size.
  final double lineHeight = 1.7;

  /// Headings are tighter than body copy so they read as separate blocks.
  final double headingLineHeight = 1.3;

  final double codeLineHeight = 1.6;

  /// Vertical space between sibling blocks, in `em` so it tracks font size.
  final double paragraphSpacing = 1.1;

  final double quoteIndent = 1.1;

  final double listIndent = 1.5;

  final int codePadding = 16;

  final int tabSize = 2;

  final double radiusSm = 6;

  final double radiusMd = 12;

  /// Appended to a user-chosen font so an unavailable family still renders.
  final String fallbackStack = 'system-ui, -apple-system, Roboto, sans-serif';

  /// Applied to code blocks when a non-system body typeface is selected.
  final String monoStack =
      'ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, '
      '"Liberation Mono", monospace';
}

class _ThemeColors {
  const _ThemeColors({
    required this.background,
    required this.text,
    required this.secondaryText,
    required this.selection,
    required this.codeBackground,
    required this.codeBorder,
    required this.link,
    required this.quoteBar,
  });

  final String background;
  final String text;
  final String secondaryText;
  final String selection;
  final String codeBackground;
  final String codeBorder;

  /// Link color, tuned per theme for contrast against [background].
  final String link;

  /// Left rule on blockquotes.
  final String quoteBar;
}
