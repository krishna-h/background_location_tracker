import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers/providers.dart';

final themeViewModelProvider = NotifierProvider<ThemeViewModel, ThemeMode>(
  ThemeViewModel.new,
);

/// Holds and persists the user's light / dark / system choice.
class ThemeViewModel extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    final index = ref.watch(sharedPreferencesProvider).getInt(_key);
    return index == null ? ThemeMode.system : ThemeMode.values[index];
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await ref.read(sharedPreferencesProvider).setInt(_key, mode.index);
  }
}
