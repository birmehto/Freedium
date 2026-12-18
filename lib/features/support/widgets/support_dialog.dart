import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/support_controller.dart';

/// Displays the support dialog: a quiet editorial card with the brand mark, a
/// short message, and icon-led rows to donate, rate, share, or star.
void showSupportDialog(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  final controller = container.read(supportControllerProvider);
  final settings = container.read(settingsControllerProvider.notifier);

  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final ink = AppTheme.ink(dialogContext);
      final muted = AppTheme.muted(dialogContext);
      final rule = AppTheme.rule(dialogContext);
      final accent = AppTheme.accent(dialogContext);
      final paper = AppTheme.paper(dialogContext);

      void choose(VoidCallback action) {
        Navigator.of(dialogContext).pop();
        action();
      }

      return Dialog(
        backgroundColor: paper,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: rule),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 46,
                          height: 46,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Support Freedium',
                              style: GoogleFonts.sourceSerif4(
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                color: ink,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Free, open-source, and ad-free.',
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'No paywalls, no trackers, no pop-ups. If Freedium just '
                    'rescued a story for you, here’s how to keep it going:',
                    style: Theme.of(dialogContext).textTheme.bodyMedium
                        ?.copyWith(color: muted, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  _SupportRow(
                    icon: LucideIcons.coffee,
                    title: 'Buy me a coffee',
                    subtitle: 'Keep the app free & ad-free',
                    tint: accent,
                    iconColor: accent,
                    animateIcon: true,
                    onTap: () => choose(controller.buyCoffee),
                  ),
                  Divider(height: 1, color: rule),
                  _SupportRow(
                    icon: LucideIcons.star,
                    title: 'Rate us',
                    subtitle: 'Help other readers find it',
                    tint: rule,
                    iconColor: ink,
                    onTap: () => choose(settings.rateApp),
                  ),
                  Divider(height: 1, color: rule),
                  _SupportRow(
                    icon: LucideIcons.share2,
                    title: 'Share the app',
                    subtitle: 'Tell a friend',
                    tint: rule,
                    iconColor: ink,
                    onTap: () => choose(controller.shareApp),
                  ),
                  Divider(height: 1, color: rule),
                  _SupportRow(
                    icon: LucideIcons.code,
                    title: 'Star on GitHub',
                    subtitle: 'Browse the source',
                    tint: rule,
                    iconColor: ink,
                    onTap: () => choose(settings.openGitHub),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: muted,
                      textStyle: const TextStyle(fontSize: 13),
                    ),
                    child: const Text('Not now, I’m reading'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _SupportRow extends StatelessWidget {
  const _SupportRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.iconColor,
    required this.onTap,
    this.animateIcon = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;
  final Color iconColor;
  final VoidCallback onTap;

  /// Gives the leading icon a gentle idle float (used for the coffee cup).
  final bool animateIcon;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: animateIcon
                  ? _FloatingIcon(icon: icon, color: iconColor)
                  : Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18, color: muted),
          ],
        ),
      ),
    );
  }
}

/// A leading icon that drifts gently up and down, so the coffee cup reads as
/// alive without drawing the eye away from the copy.
class _FloatingIcon extends StatefulWidget {
  const _FloatingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  State<_FloatingIcon> createState() => _FloatingIconState();
}

class _FloatingIconState extends State<_FloatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, -1.8 * _t.value),
          child: Transform.scale(scale: 1 + 0.04 * _t.value, child: child),
        );
      },
      child: Icon(widget.icon, size: 19, color: widget.color),
    );
  }
}
