import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/mirror_source.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../controllers/settings_controller.dart';

void showMirrorDialog(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  final controller = container.read(settingsControllerProvider.notifier);
  final selected =
      container.read(settingsControllerProvider).preferredMirror ?? '';

  final options = <(String, String, String?)>[
    ('Auto', '', 'Let Freedium choose'),
    for (final mirror in MirrorCatalog.createDefaults())
      (mirror.name, mirror.id, mirror.url),
  ];

  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppTheme.paper(dialogContext),
      surfaceTintColor: Colors.transparent,
      title: Text(
        'Preferred Mirror',
        style: GoogleFonts.sourceSerif4(
          fontSize: 21,
          fontWeight: FontWeight.w600,
          color: AppTheme.ink(dialogContext),
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < options.length; i++) ...[
              _DialogOption(
                label: options[i].$1,
                subtitle: options[i].$3,
                selected: selected == options[i].$2,
                onTap: () {
                  final id = options[i].$2;
                  controller.setPreferredMirror(id.isEmpty ? null : id);
                  Navigator.of(dialogContext).pop();
                },
              ),
              if (i < options.length - 1)
                Divider(height: 1, color: AppTheme.rule(dialogContext)),
            ],
          ],
        ),
      ),
    ),
  );
}

class _DialogOption extends StatelessWidget {
  const _DialogOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);

    return InkResponse(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: ink),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs / 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: muted),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                Icon(
                  LucideIcons.check,
                  size: 18,
                  color: AppTheme.accent(context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
