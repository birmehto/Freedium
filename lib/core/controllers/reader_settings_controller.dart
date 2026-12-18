import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/service_providers.dart';
import '../reader/models/reader_settings.dart';
import '../storage/preferences_store.dart';

/// The reader's typography, shared by the settings screen and the reader so a
/// change in one is immediately visible in the other.
final readerSettingsProvider =
    NotifierProvider<ReaderSettingsController, ReaderSettings>(
      ReaderSettingsController.new,
    );

class ReaderSettingsController extends Notifier<ReaderSettings> {
  Timer? _persistTimer;
  late PreferencesStore _preferences;

  @override
  ReaderSettings build() {
    _preferences = ref.watch(storageServiceProvider).preferences;
    // Capture the store now: calling ref.read during onDispose trips Riverpod's
    // debug assertion against reading providers while disposing.
    ref.onDispose(() => _flushTo(_preferences));
    return _preferences.readerSettings;
  }

  void update(ReaderSettings settings) {
    state = settings;
    // Dragging the font-size slider must not queue a JSON encode and a database
    // write on every pointer tick; the document itself is restyled immediately
    // by the reader's listener.
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 300), flush);
  }

  void setFontSize(double size) {
    update(
      state.copyWith(
        fontSize: size.clamp(
          ReaderSettings.kMinFontSize,
          ReaderSettings.kMaxFontSize,
        ),
      ),
    );
  }

  /// Writes any pending change immediately.
  void flush() => _flushTo(_preferences);

  void _flushTo(PreferencesStore preferences) {
    _persistTimer?.cancel();
    _persistTimer = null;
    preferences.readerSettings = state;
  }

  /// Re-reads settings in case the reader wrote them while the settings screen
  /// was closed.
  void sync() {
    final stored = _preferences.readerSettings;
    if (stored != state) state = stored;
  }
}
