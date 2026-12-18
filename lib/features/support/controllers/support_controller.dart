import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/external_launcher.dart';
import '../../../core/widgets/app_snackbar.dart';

/// Drives the "support Freedium" option: opening the donation page.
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
}
