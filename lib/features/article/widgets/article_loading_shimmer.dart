import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

/// Quiet editorial skeleton shown while an article performs its initial load.
///
/// Covers the WebView with the app's paper surface so unstyled mirror HTML
/// never flashes before the reader stylesheet arrives, and disables motion
/// when the OS requests reduced animations.
class ArticleLoadingShimmer extends StatefulWidget {
  const ArticleLoadingShimmer({super.key});

  @override
  State<ArticleLoadingShimmer> createState() => _ArticleLoadingShimmerState();
}

class _ArticleLoadingShimmerState extends State<ArticleLoadingShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paper = AppTheme.paper(context);
    final baseColor = isDark
        ? const Color(0xFF1A1A1A)
        : const Color(0xFFEBEBEB);
    final highlightColor = isDark
        ? const Color(0xFF2B2B2B)
        : const Color(0xFFF6F6F6);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final skeleton = _SkeletonLayout(color: baseColor);

    return ColoredBox(
      color: paper,
      child: RepaintBoundary(
        child: reduceMotion
            ? skeleton
            : AnimatedBuilder(
                animation: _controller,
                child: skeleton,
                builder: (context, child) {
                  final slide = (_controller.value * 2.6) - 1.3;
                  return ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment(slide - 0.6, -0.2),
                      end: Alignment(slide + 0.6, 0.2),
                      colors: [baseColor, highlightColor, baseColor],
                      stops: const [0.0, 0.5, 1.0],
                    ).createShader(bounds),
                    child: child,
                  );
                },
              ),
      ),
    );
  }
}

class _SkeletonLayout extends StatelessWidget {
  const _SkeletonLayout({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Bar(height: 200, radius: 10, color: color),
              const SizedBox(height: AppSpacing.xl),
              _Bar(width: 120, height: 12, radius: 4, color: color),
              const SizedBox(height: AppSpacing.md),
              _Bar(height: 26, radius: 6, color: color),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.72,
                child: _Bar(height: 26, radius: 6, color: color),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Bar(width: 128, height: 12, radius: 4, color: color),
                      const SizedBox(height: 6),
                      _Bar(width: 88, height: 10, radius: 4, color: color),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              _Bar(height: 14, radius: 4, color: color),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.96,
                child: _Bar(height: 14, radius: 4, color: color),
              ),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.92,
                child: _Bar(height: 14, radius: 4, color: color),
              ),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.68,
                child: _Bar(height: 14, radius: 4, color: color),
              ),
              const SizedBox(height: 24),
              _Bar(height: 14, radius: 4, color: color),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.94,
                child: _Bar(height: 14, radius: 4, color: color),
              ),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.84,
                child: _Bar(height: 14, radius: 4, color: color),
              ),
              const SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.5,
                child: _Bar(height: 14, radius: 4, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.height,
    required this.radius,
    required this.color,
    this.width = double.infinity,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
