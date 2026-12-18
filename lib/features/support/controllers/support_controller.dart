import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_log.dart';
import '../../../core/utils/external_launcher.dart';
import '../../../core/widgets/app_snackbar.dart';

/// Drives the "support Freedium" option: opening the donation page and
/// spreading the word.
final supportControllerProvider = Provider<SupportController>(
  (ref) => SupportController(),
);

class SupportController {
  Future<void> buyCoffee() async {
    final opened = await ExternalLauncher.open(
      AppConstants.supportUrl,
      logName: 'Support',
    );
    if (!opened) {
      AppSnackbar.message('Could not open the support page');
    }
  }

  /// Opens the system share sheet so a reader can recommend Freedium.
  Future<void> shareApp() async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Freedium',
          text:
              'Read Medium stories free, ad-free, and without the clutter — '
              'get Freedium: ${AppConstants.playStoreUrl}',
        ),
      );
    } catch (error) {
      appLog('Could not share the app: $error', name: 'Support');
      AppSnackbar.message('Could not share the app');
    }
  }
}
