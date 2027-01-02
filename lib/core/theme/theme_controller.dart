import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController({SharedPreferencesAsync? preferences})
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const String _storageKey = 'app_theme_mode_v1';

  final SharedPreferencesAsync _prefs;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    try {
      final raw = await _prefs.getString(_storageKey);
      _themeMode = switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      notifyListeners();
    } catch (_) {
      // Fall back to system theme if storage cannot be read.
    }
  }

  bool isCurrentlyDark(Brightness platformBrightness) {
    return switch (_themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };
  }

  Future<ThemeMode> toggle({required Brightness platformBrightness}) async {
    final nextMode = isCurrentlyDark(platformBrightness)
        ? ThemeMode.light
        : ThemeMode.dark;
    _themeMode = nextMode;
    notifyListeners();
    try {
      await _prefs.setString(
        _storageKey,
        nextMode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Theme still applies in-memory even if persistence fails.
    }
    return nextMode;
  }
}
