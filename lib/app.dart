import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import 'core/controllers/theme_controller.dart';
import 'core/navigation/app_navigation.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_snackbar.dart';

class Freedium extends ConsumerWidget {
  const Freedium({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferredMode = ref.watch(
      themeControllerProvider.select((state) => state.preferredMode),
    );

    return MaterialApp(
      title: 'Freedium',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: AppTheme.themeMode(preferredMode),
      // Android 15+ draws the app edge to edge and ignores the navigation bar
      // colour, so the bars are made transparent here and their icons follow
      // the theme. Every screen keeps its content clear of them with SafeArea.
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
            // The 80% scrim Android adds under three-button navigation would
            // otherwise show as a grey band below the tab bar.
            systemNavigationBarContrastEnforced: false,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AppShell(),
    );
  }
}
