import 'package:material_ui/material_ui.dart';

/// Shared spacing scale used across Freedium screens, sheets, and components.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 48;

  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(
    xl,
    xxxl,
    xl,
    xxl,
  );
  static const EdgeInsets settingsScreenPadding = EdgeInsets.fromLTRB(
    xl,
    xxxl,
    xl,
    huge,
  );
  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(lg, xxs, lg, sm);
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
}
