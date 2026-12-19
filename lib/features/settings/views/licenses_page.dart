import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../controllers/settings_controller.dart';

/// Full editorial page showing app license, icons attribution, disclaimer,
/// privacy summary, and a link to Flutter's package license browser.
class LicensesPage extends ConsumerWidget {
  const LicensesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(
      settingsControllerProvider.select((state) => state.appVersion),
    );
    final label = version.isEmpty ? 'Freedium' : 'Freedium $version';
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);

    return Scaffold(
      backgroundColor: AppTheme.paper(context),
      appBar: AppBar(
        backgroundColor: AppTheme.paper(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 21),
          color: ink,
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: rule),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.huge,
          ),
          children: [
            Text(
              'Licenses & Credits',
              style: GoogleFonts.sourceSerif4(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: ink,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$label\nCopyright © 2025–2026 Bir Mehto · MIT License.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: muted, height: 1.5),
            ),
            const SizedBox(height: AppSpacing.xxl),
            const _Section(
              title: 'ICONS',
              body: 'Lucide Icons — Lucide contributors (MIT License).',
            ),
            const _Divider(),
            const _Section(
              title: 'DISCLAIMER',
              body:
                  'Not affiliated with, endorsed by, or connected to Medium. '
                  'Stories belong to their authors and load from independent '
                  'third-party mirrors.',
            ),
            const _Divider(),
            const _Section(
              title: 'PRIVACY',
              body:
                  'No ads, no analytics, no accounts — your reading stays on '
                  'your device.',
            ),
            const _Divider(),
            const SizedBox(height: AppSpacing.sm),
            InkResponse(
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Freedium',
                applicationVersion: version.isEmpty ? null : version,
                applicationLegalese: '© 2025–2026 Bir Mehto · MIT License',
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Open-source licenses',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: ink),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'View licenses for Flutter and Dart packages',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: muted),
                            ),
                          ],
                        ),
                      ),
                      Icon(LucideIcons.chevronRight, size: 18, color: muted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppTheme.muted(context), letterSpacing: 1.6),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppTheme.ink(context), height: 1.55),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, color: AppTheme.rule(context));
}
