import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Optional stored theme preference injected at startup (e.g., once a local
/// persistence package is approved). `null` means the user has not explicitly
/// saved a preference yet.
final storedThemeModeProvider = Provider<ThemeMode?>((ref) => null);

/// Holds the active theme mode (`system`, `light`, or `dark`).
///
/// Defaults to **dark** only when no stored user preference exists, and never
/// overrides a saved choice.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final stored = ref.watch(storedThemeModeProvider);
    return stored ?? ThemeMode.dark;
  }

  void setMode(ThemeMode mode) => state = mode;

  void toggleLightDark(Brightness currentBrightness) {
    state = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
