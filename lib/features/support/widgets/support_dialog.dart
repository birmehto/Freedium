import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/support_controller.dart';

/// Displays the support dialog with options to donate, rate, share, or star.
void showSupportDialog(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  final controller = container.read(supportControllerProvider);
  final settings = container.read(settingsControllerProvider.notifier);

  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppTheme.paper(dialogContext),
      surfaceTintColor: Colors.transparent,
      title: Text(
        'Support Freedium',
        style: GoogleFonts.sourceSerif4(
          fontSize: 21,
          fontWeight: FontWeight.w600,
          color: AppTheme.ink(dialogContext),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Freedium is free, open-source, and ad-free — no paywalls, no '
              'trackers, no pop-ups.\n\n'
              'If it just rescued a story for you, here’s how you can keep it '
              'going:',
              style: Theme.of(dialogContext).textTheme.bodyMedium
                  ?.copyWith(color: AppTheme.muted(dialogContext), height: 1.5),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(controller.buyCoffee());
              },
              icon: const Icon(LucideIcons.coffee, size: 18),
              label: const Text('Buy me a coffee'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.ink(dialogContext),
                foregroundColor: AppTheme.paper(dialogContext),
                elevation: 0,
                shape: const RoundedRectangleBorder(),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(settings.rateApp());
              },
              icon: const Icon(LucideIcons.star, size: 18),
              label: const Text('Rate us'),
              style: _outlined(context),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(controller.shareApp());
              },
              icon: const Icon(LucideIcons.share2, size: 18),
              label: const Text('Share the app'),
              style: _outlined(context),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(settings.openGitHub());
              },
              icon: const Icon(LucideIcons.code, size: 18),
              label: const Text('Star on GitHub'),
              style: _outlined(context),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.muted(dialogContext),
            textStyle: const TextStyle(fontSize: 12),
          ),
          child: const Text('Not now, I’m reading'),
        ),
      ],
    ),
  );
}

/// The quiet outline used by the secondary support actions.
ButtonStyle _outlined(BuildContext context) => OutlinedButton.styleFrom(
  foregroundColor: AppTheme.ink(context),
  side: BorderSide(color: AppTheme.rule(context)),
  shape: const RoundedRectangleBorder(),
);
