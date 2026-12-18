import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/animation/app_animator.dart';
import '../../../core/controllers/app_controllers.dart';
import '../../../core/reader/models/reader_settings.dart';
import '../../../core/reader/models/reader_theme_mode.dart';
import '../../../core/reader/reader_theme.dart';
import '../../../core/theme/app_theme.dart';

/// Sample size of the miniature reader, in logical pixels.
const _kPreviewFontSize = 16.0;

/// Opens the one appearance editor shared by Settings and the reader.
///
/// The sheet watches and writes [readerSettingsProvider] itself, so callers do
/// not have to thread state or callbacks through the route.
Future<T?> showReaderAppearanceSheet<T>(BuildContext context) {
  final systemDark = Theme.of(context).brightness == Brightness.dark;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    // The sheet owns its own SafeArea below, and the modal route has to leave
    // the status bar alone: on Android 15+ the sheet would otherwise paint
    // under the navigation bar.
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppTheme.paper(context),
    barrierColor: AppTheme.scrim(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.92,
    ),
    builder: (_) => _ReaderAppearanceSheet(systemDark: systemDark),
  );
}

class _ReaderAppearanceSheet extends ConsumerWidget {
  const _ReaderAppearanceSheet({required this.systemDark});

  final bool systemDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(readerSettingsProvider);
    final controller = ref.read(readerSettingsProvider.notifier);
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);

    // The typeface rows show their sample against the reader's own palette, so
    // the glyph a reader judges is the one the article will paint.
    final preview = ReaderTheme.previewColors(settings, systemDark: systemDark);
    final previewBackground = ReaderTheme.hexToColor(preview.background);
    final previewText = ReaderTheme.hexToColor(preview.text);

    final isDefault =
        settings.themeMode == ReaderThemeMode.system &&
        settings.fontFamily == ReaderSettings.kDefaultFontFamily &&
        settings.fontSize == ReaderSettings.kDefaultFontSize;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 12, 0),
            child: Row(
              // The title wraps to two lines at large system text; keeping the
              // row top-aligned leaves the close control beside the first line
              // instead of floating halfway down the block.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Reader Appearance',
                    style: GoogleFonts.sourceSerif4(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: Icon(LucideIcons.x, size: 20, color: muted),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              // The sheet itself paints behind the navigation bar, so the
              // scrollable has to carry that inset or its last control sits
              // under the system buttons.
              padding: EdgeInsets.fromLTRB(
                24,
                8,
                24,
                8 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A miniature of the reader, repainted from the same palette
                  // the stylesheet uses, so every change is visible before it is
                  // applied.
                  AppAnimator.switcher(
                    // Font size is applied live; only theme and family swap the
                    // preview.
                    key: Object.hash(settings.themeMode, settings.fontFamily),
                    child: _ReaderPreview(
                      settings: settings,
                      systemDark: systemDark,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const _SectionLabel('Theme'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mode in ReaderThemeMode.values)
                        _ThemeChip(
                          mode: mode,
                          selected: settings.themeMode == mode,
                          systemDark: systemDark,
                          onTap: () => controller.update(
                            settings.copyWith(themeMode: mode),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const _SectionLabel('Typeface'),
                  const SizedBox(height: 12),
                  // Single horizontal pill strip saves ~190 px over 4 stacked
                  // rows so Theme, Typeface, and Text size stay above the fold.
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < _families.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _FontChip(
                            family: _families[i],
                            selected: settings.fontFamily == _families[i],
                            previewBackground: previewBackground,
                            previewText: previewText,
                            onTap: () => controller.update(
                              settings.copyWith(fontFamily: _families[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const _SectionLabel('Text size'),
                      const Spacer(),
                      Text(
                        '${settings.fontSize.toStringAsFixed(0)} px',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: ink),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _SizeControl(
                    size: settings.fontSize,
                    onChanged: (size) =>
                        controller.update(settings.copyWith(fontSize: size)),
                  ),
                  const SizedBox(height: 20),
                  Divider(height: 1, color: rule),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: isDefault
                          ? null
                          : () => controller.update(const ReaderSettings()),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(LucideIcons.rotateCcw, size: 18),
                      label: const Text('Reset defaults'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const List<String> _families = [
    'System',
    'Georgia',
    'Inter',
    'Merriweather',
  ];
}

/// A small uppercase heading, matching the labels used across Settings.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: AppTheme.muted(context), letterSpacing: 1.6),
    );
  }
}

/// One theme option: its palette as a swatch, its name, and a tick when chosen.
class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.mode,
    required this.selected,
    required this.systemDark,
    required this.onTap,
  });

  final ReaderThemeMode mode;
  final bool selected;
  final bool systemDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);

    return MergeSemantics(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkResponse(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              border: Border.all(color: selected ? ink : rule),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ThemeSwatch(mode: mode, systemDark: systemDark),
                const SizedBox(width: 9),
                Text(
                  mode.label,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: selected ? ink : muted),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(LucideIcons.check, size: 14, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal typeface chip matching `_ThemeChip`, showing a tiny
/// `Aa` sample in the target font next to its name.
class _FontChip extends StatelessWidget {
  const _FontChip({
    required this.family,
    required this.selected,
    required this.previewBackground,
    required this.previewText,
    required this.onTap,
  });

  final String family;
  final bool selected;
  final Color previewBackground;
  final Color previewText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);

    return MergeSemantics(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkResponse(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: selected ? ink : rule),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: previewBackground,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: previewText.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Text(
                    'Aa',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: _fontFamily(family),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: previewText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  family,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: selected ? ink : muted),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(LucideIcons.check, size: 14, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String? _fontFamily(String family) => switch (family) {
    'System' => null,
    'Inter' => GoogleFonts.inter().fontFamily,
    _ => family,
  };
}

/// Decrease / slider / increase, with the value shown in the section header.
class _SizeControl extends StatelessWidget {
  const _SizeControl({required this.size, required this.onChanged});

  final double size;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);

    void step(double delta) => onChanged(
      (size + delta).clamp(
        ReaderSettings.kMinFontSize,
        ReaderSettings.kMaxFontSize,
      ),
    );

    return Row(
      children: [
        IconButton(
          onPressed: size > ReaderSettings.kMinFontSize ? () => step(-1) : null,
          tooltip: 'Smaller text',
          icon: Text(
            'A',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: size > ReaderSettings.kMinFontSize ? ink : muted,
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            label: 'Text size',
            value: '${size.toStringAsFixed(0)} pixels',
            child: Slider(
              value: size,
              min: ReaderSettings.kMinFontSize,
              max: ReaderSettings.kMaxFontSize,
              divisions: ReaderSettings.kFontSizeDivisions,
              onChangeEnd: (_) => onChanged(size),
              onChanged: onChanged,
            ),
          ),
        ),
        IconButton(
          onPressed: size < ReaderSettings.kMaxFontSize ? () => step(1) : null,
          tooltip: 'Larger text',
          icon: Text(
            'A',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: size < ReaderSettings.kMaxFontSize ? ink : muted,
            ),
          ),
        ),
      ],
    );
  }
}

/// A live miniature of the reader, painted from exactly the colors the
/// stylesheet applies.
class _ReaderPreview extends StatelessWidget {
  const _ReaderPreview({required this.settings, required this.systemDark});

  final ReaderSettings settings;
  final bool systemDark;

  @override
  Widget build(BuildContext context) {
    final preview = ReaderTheme.previewColors(settings, systemDark: systemDark);
    final text = ReaderTheme.hexToColor(preview.text);
    final secondary = ReaderTheme.hexToColor(preview.secondaryText);
    final link = ReaderTheme.hexToColor(preview.link);
    final fontFamily = settings.isSystemFont ? null : settings.fontFamily;

    // The sample is drawn at a fixed size, not at `settings.fontSize`: this
    // sheet is app UI, and dragging the slider must not resize it. The slider's
    // own label reports the value, and the article behind the sheet — a WebView
    // that never sees Flutter's text scale — is where the size is actually
    // visible. `withNoTextScaling` below keeps the OS font setting from
    // inflating the sample either, so it stays a truthful miniature.
    const size = _kPreviewFontSize;

    return MediaQuery.withNoTextScaling(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ReaderTheme.hexToColor(preview.background),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: text.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aa',
                    style: TextStyle(
                      color: text,
                      fontFamily: fontFamily,
                      fontSize: size * 1.5,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: text.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _resolvedModeLabel,
                      style: TextStyle(
                        color: text,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'The shape of readable text',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: text,
                  fontFamily: fontFamily,
                  fontSize: size,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Good reading keeps its rhythm in any light — '
                'a comfortable line, the same words, a calmer surface.',
                style: TextStyle(
                  color: secondary,
                  fontFamily: fontFamily,
                  fontSize: size,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Read the full story',
                    style: TextStyle(
                      color: link,
                      fontFamily: fontFamily,
                      fontSize: size * 0.9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(LucideIcons.arrowRight, size: 16, color: link),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _resolvedModeLabel => switch (settings.themeMode) {
    ReaderThemeMode.system => systemDark ? 'Dark' : 'Light',
    ReaderThemeMode.light => 'Light',
    ReaderThemeMode.dark => 'Dark',
    ReaderThemeMode.sepia => 'Sepia',
    ReaderThemeMode.oled => 'OLED',
  };
}

/// A swatch of the palette a theme chip selects.
class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.mode, required this.systemDark});

  final ReaderThemeMode mode;
  final bool systemDark;

  @override
  Widget build(BuildContext context) {
    final preview = ReaderTheme.previewColors(
      ReaderSettings(themeMode: mode),
      systemDark: systemDark,
    );
    final background = ReaderTheme.hexToColor(preview.background);
    final text = ReaderTheme.hexToColor(preview.text);

    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: text.withValues(alpha: 0.28)),
      ),
    );
  }
}
