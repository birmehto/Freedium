import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart'
    show WidgetsBinding, WidgetsBindingObserver;

import '../providers/service_providers.dart';
import '../storage/preferences_store.dart';

/// App-wide theme state, resolved from the saved preference and the platform.
class AppThemeState {
  const AppThemeState({required this.preferredMode, required this.isDarkMode});

  final String preferredMode;
  final bool isDarkMode;

  AppThemeState copyWith({String? preferredMode, bool? isDarkMode}) {
    return AppThemeState(
      preferredMode: preferredMode ?? this.preferredMode,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }
}

/// Owns the theme mode and keeps it in sync with the OS setting.
final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemeState>(ThemeController.new);

class ThemeController extends Notifier<AppThemeState>
    with WidgetsBindingObserver {
  @override
  AppThemeState build() {
    final preferences = ref.watch(storageServiceProvider).preferences;
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    return AppThemeState(
      preferredMode: preferences.themeMode,
      isDarkMode: preferences.isDarkMode,
    );
  }

  @override
  void didChangePlatformBrightness() {
    final preferences = ref.read(storageServiceProvider).preferences;
    if (state.preferredMode != PreferencesStore.modeSystem) return;
    state = state.copyWith(isDarkMode: preferences.isDarkMode);
  }

  void setThemeMode(String mode) {
    ref.read(storageServiceProvider).preferences.themeMode = mode;
    _sync();
  }

  void toggleTheme(bool dark) {
    setThemeMode(dark ? PreferencesStore.modeDark : PreferencesStore.modeLight);
  }

  void toggleDarkMode() => toggleTheme(!state.isDarkMode);

  void _sync() {
    final preferences = ref.read(storageServiceProvider).preferences;
    state = state.copyWith(
      preferredMode: preferences.themeMode,
      isDarkMode: preferences.isDarkMode,
    );
  }
}
