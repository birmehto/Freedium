import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/animation/app_animator.dart';
import '../../../core/controllers/reader_settings_controller.dart';
import '../../../core/reader/models/reader_settings.dart';
import '../../../core/reader/models/reader_theme_mode.dart';
import '../../../core/reader/reader_theme.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

/// Opens the one appearance editor shared by Settings and the reader.
///
/// Pass `showPreview: false` when opening above a live article so the sheet
/// stays compact and the reader itself acts as the preview.
Future<T?> showReaderAppearanceSheet<T>(
  BuildContext context, {
  bool showPreview = true,
}) {
  final systemDark = Theme.of(context).brightness == Brightness.dark;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppTheme.paper(context),
    // Lighter scrim over the live article so theme and font edits read clearly
    // on the page behind the sheet.
    barrierColor: showPreview
        ? AppTheme.scrim(context)
        : Colors.black.withValues(alpha: 0.24),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.92,
    ),
    builder: (_) => _ReaderAppearanceSheet(
      systemDark: systemDark,
      showPreview: showPreview,
    ),
  );
}

class _ReaderAppearanceSheet extends ConsumerWidget {
  const _ReaderAppearanceSheet({
    required this.systemDark,
    required this.showPreview,
  });

  final bool systemDark;
  final bool showPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(readerSettingsProvider);
    final controller = ref.read(readerSettingsProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);
    final groupSurface = isDark
        ? const Color(0xFF151515)
        : const Color(0xFFF5F5F3);
    final groupDivider = isDark
        ? const Color(0xFF262626)
        : const Color(0xFFE6E6E2);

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
            padding: const EdgeInsets.fromLTRB(22, 0, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Reader Appearance',
                    style: GoogleFonts.sourceSerif4(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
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
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xxs,
                AppSpacing.lg,
                AppSpacing.sm + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showPreview) ...[
                    AppAnimator.switcher(
                      key: Object.hash(settings.themeMode, settings.fontFamily),
                      child: _ReaderPreview(
                        settings: settings,
                        systemDark: systemDark,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  // Single grouped card inspired by Apple Books / Instapaper:
                  // one calm surface holding Theme, Typeface, and Text size.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: groupSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: rule.withValues(alpha: isDark ? 0.5 : 0.7),
                        width: 0.75,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _GroupLabel('Theme'),
                              const SizedBox(height: 14),
                              _ThemeCircleRow(
                                selectedMode: settings.themeMode,
                                systemDark: systemDark,
                                onSelected: (mode) => controller.update(
                                  settings.copyWith(themeMode: mode),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 0.75,
                          color: groupDivider,
                        ),
                        Padding(
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _GroupLabel('Typeface'),
                              const SizedBox(height: 14),
                              _FontCircleRow(
                                selectedFamily: settings.fontFamily,
                                onSelected: (family) => controller.update(
                                  settings.copyWith(fontFamily: family),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 0.75,
                          color: groupDivider,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const _GroupLabel('Text size'),
                                  const Spacer(),
                                  Text(
                                    '${settings.fontSize.toStringAsFixed(0)} px',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: ink,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              _SizeSlider(
                                size: settings.fontSize,
                                surfaceColor: groupSurface,
                                onChanged: (size) => controller.update(
                                  settings.copyWith(fontSize: size),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: isDefault
                          ? null
                          : () => controller.update(const ReaderSettings()),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        foregroundColor: muted,
                      ),
                      icon: const Icon(LucideIcons.rotateCcw, size: 15),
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
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: AppTheme.muted(context),
        fontSize: 11,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

/// Shared horizontal row of evenly spaced circles that falls back to scrolling
/// on narrow viewports or enlarged system text scales.
class _ResponsiveCircleRow extends StatelessWidget {
  const _ResponsiveCircleRow({
    required this.children,
    required this.minFitWidth,
    required this.scrollWidth,
    this.maxFitTextScale = double.infinity,
  });

  final List<Widget> children;
  final double minFitWidth;
  final double scrollWidth;
  final double maxFitTextScale;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final row = Row(children: children);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= minFitWidth && scale <= maxFitTextScale) {
          return row;
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: scrollWidth, child: row),
        );
      },
    );
  }
}

/// Shared circular option tile with double-ring active state and label below.
class _CircleOptionTile extends StatelessWidget {
  const _CircleOptionTile({
    required this.label,
    required this.selected,
    required this.size,
    required this.labelSize,
    required this.child,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double size;
  final double labelSize;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);

    return MergeSemantics(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: size * 0.7,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: size,
                height: size,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? ink : Colors.transparent,
                    width: 1.8,
                  ),
                ),
                child: child,
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: labelSize,
                  color: selected ? ink : muted,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pure circular color swatches — no repeated `Aa` inside Theme dots so color
/// alone signals paper warmth and brightness.
class _ThemeCircleRow extends StatelessWidget {
  const _ThemeCircleRow({
    required this.selectedMode,
    required this.systemDark,
    required this.onSelected,
  });

  final ReaderThemeMode selectedMode;
  final bool systemDark;
  final ValueChanged<ReaderThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return _ResponsiveCircleRow(
      minFitWidth: 260,
      scrollWidth: 290,
      children: [
        for (final mode in ReaderThemeMode.values)
          Expanded(
            child: _ThemeColorCircle(
              mode: mode,
              selected: selectedMode == mode,
              systemDark: systemDark,
              onTap: () => onSelected(mode),
            ),
          ),
      ],
    );
  }
}

class _ThemeColorCircle extends StatelessWidget {
  const _ThemeColorCircle({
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Deliberately separate Dark (#262626 + brighter rim) from OLED (#000000 +
    // crisp hairline) so the two remain visibly distinct on dark sheets.
    final (Color fill, Color innerBorder) = switch (mode) {
      ReaderThemeMode.system => (Colors.transparent, Colors.transparent),
      ReaderThemeMode.light => (
        const Color(0xFFFFFFFF),
        Colors.black.withValues(alpha: 0.12),
      ),
      ReaderThemeMode.sepia => (
        const Color(0xFFF3E9D2),
        const Color(0xFF5B4636).withValues(alpha: 0.18),
      ),
      ReaderThemeMode.dark => (
        const Color(0xFF262626),
        Colors.white.withValues(alpha: 0.22),
      ),
      ReaderThemeMode.oled => (
        const Color(0xFF000000),
        Colors.white.withValues(alpha: isDark ? 0.32 : 0.14),
      ),
    };

    final swatch = mode == ReaderThemeMode.system
        ? const ClipOval(
            child: CustomPaint(
              painter: _SystemSplitPainter(),
              child: SizedBox.expand(),
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: Border.all(color: innerBorder),
            ),
            child: const SizedBox.expand(),
          );

    return _CircleOptionTile(
      label: mode.label,
      selected: selected,
      size: 44,
      labelSize: 11.5,
      onTap: onTap,
      child: swatch,
    );
  }
}

/// Diagonal white/charcoal circle communicating System light/dark mode.
class _SystemSplitPainter extends CustomPainter {
  const _SystemSplitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final lightPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(0, size.height)
      ..close();
    final darkPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(lightPath, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(darkPath, Paint()..color = const Color(0xFF1F1F1F));
    canvas.drawOval(
      Offset.zero & size,
      Paint()
        ..color = Colors.grey.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Circular `Aa` typeface selector — font shape is the signal here.
class _FontCircleRow extends StatelessWidget {
  const _FontCircleRow({
    required this.selectedFamily,
    required this.onSelected,
  });

  final String selectedFamily;
  final ValueChanged<String> onSelected;

  static const List<String> _families = [
    'System',
    'Georgia',
    'Inter',
    'Merriweather',
  ];

  @override
  Widget build(BuildContext context) {
    return _ResponsiveCircleRow(
      minFitWidth: 270,
      scrollWidth: 340,
      maxFitTextScale: 1.25,
      children: [
        for (final family in _families)
          Expanded(
            child: _FontCircleTile(
              family: family,
              selected: selectedFamily == family,
              onTap: () => onSelected(family),
            ),
          ),
      ],
    );
  }
}

class _FontCircleTile extends StatelessWidget {
  const _FontCircleTile({
    required this.family,
    required this.selected,
    required this.onTap,
  });

  final String family;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = AppTheme.ink(context);
    final paper = AppTheme.paper(context);
    final idleFill = isDark ? const Color(0xFF232323) : const Color(0xFFFFFFFF);
    final idleBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);
    final resolvedFont = _fontFamily(family);

    return _CircleOptionTile(
      label: family,
      selected: selected,
      size: 46,
      labelSize: 11,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? ink : idleFill,
          shape: BoxShape.circle,
          border: selected ? null : Border.all(color: idleBorder),
        ),
        child: Center(
          child: Text(
            'Aa',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: resolvedFont,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: selected ? paper : ink,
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

/// Minimalist dual-anchor `a` / `A` hairline slider.
class _SizeSlider extends StatelessWidget {
  const _SizeSlider({
    required this.size,
    required this.surfaceColor,
    required this.onChanged,
  });

  final double size;
  final Color surfaceColor;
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
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            label: 'Text size',
            value: '${size.toStringAsFixed(0)} pixels',
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: ink,
                inactiveTrackColor: muted.withValues(alpha: 0.24),
                thumbColor: ink,
                overlayColor: ink.withValues(alpha: 0.10),
                trackHeight: 3,
                thumbShape: _RingSliderThumb(ringColor: surfaceColor),
              ),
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
        ),
        IconButton(
          onPressed: size < ReaderSettings.kMaxFontSize ? () => step(1) : null,
          tooltip: 'Larger text',
          icon: Text(
            'A',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: size < ReaderSettings.kMaxFontSize ? ink : muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _RingSliderThumb extends SliderComponentShape {
  const _RingSliderThumb({required this.ringColor});

  final Color ringColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, 9.5, Paint()..color = ringColor);
    canvas.drawCircle(
      center,
      7.5,
      Paint()..color = sliderTheme.thumbColor ?? const Color(0xFF111111),
    );
  }
}

/// Compact miniature shown when the sheet is opened from Settings (where no
/// live article sits behind it).
class _ReaderPreview extends StatelessWidget {
  const _ReaderPreview({required this.settings, required this.systemDark});

  final ReaderSettings settings;
  final bool systemDark;

  @override
  Widget build(BuildContext context) {
    final preview = ReaderTheme.previewColors(settings, systemDark: systemDark);
    final bg = ReaderTheme.hexToColor(preview.background);
    final text = ReaderTheme.hexToColor(preview.text);
    final secondary = ReaderTheme.hexToColor(preview.secondaryText);
    final link = ReaderTheme.hexToColor(preview.link);
    final fontFamily = settings.isSystemFont ? null : settings.fontFamily;
    final bodySize = settings.fontSize.clamp(
      ReaderSettings.kMinFontSize,
      ReaderSettings.kMaxFontSize,
    );
    final titleSize = (bodySize * 1.12).clamp(14.0, 26.0);

    return MediaQuery.withNoTextScaling(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: text.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'The shape of readable text',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: text,
                  fontFamily: fontFamily,
                  fontSize: titleSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Good reading keeps its rhythm in any light — '
                'a comfortable line, the same words, a calmer surface.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: secondary,
                  fontFamily: fontFamily,
                  fontSize: bodySize,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Read the full story',
                    style: TextStyle(
                      color: link,
                      fontFamily: fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(LucideIcons.arrowRight, size: 13, color: link),
                  const Spacer(),
                  Text(
                    _resolvedModeLabel.toUpperCase(),
                    style: TextStyle(
                      color: secondary.withValues(alpha: 0.78),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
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
