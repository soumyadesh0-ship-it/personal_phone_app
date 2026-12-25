import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Persists non-sensitive UI appearance preferences (Light / Dark / System)
/// separately from the encrypted journal database.
abstract interface class ThemePreferenceStore {
  Future<ThemeMode> load();
  Future<void> save(ThemeMode mode);
}

/// File-backed store saving `app_preferences.json` in app documents storage.
///
/// Contains only non-private UI preference state—never journal data or keys.
class FileThemePreferenceStore implements ThemePreferenceStore {
  FileThemePreferenceStore({Future<Directory> Function()? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  static const String _fileName = 'app_preferences.json';
  static const String _themeKey = 'theme_mode';

  final Future<Directory> Function() _directoryProvider;

  Future<File> _preferencesFile() async {
    final dir = await _directoryProvider();
    return File(p.join(dir.path, _fileName));
  }

  @override
  Future<ThemeMode> load() async {
    try {
      final file = await _preferencesFile();
      if (!await file.exists()) return ThemeMode.system;

      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return ThemeMode.system;

      return _parseMode(decoded[_themeKey] as String?);
    } catch (_) {
      return ThemeMode.system;
    }
  }

  @override
  Future<void> save(ThemeMode mode) async {
    final file = await _preferencesFile();
    Map<String, dynamic> data = {};
    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {
        data = {};
      }
    }

    data[_themeKey] = _serializeMode(mode);
    await file.writeAsString(jsonEncode(data), flush: true);
  }

  static ThemeMode _parseMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String _serializeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}

/// Manages active [ThemeMode] and persists changes immediately.
class ThemeController extends ChangeNotifier {
  ThemeController({ThemePreferenceStore? store})
      : _store = store ?? FileThemePreferenceStore();

  final ThemePreferenceStore _store;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Loads the persisted appearance preference from disk.
  Future<void> loadPreference() async {
    final saved = await _store.load();
    if (saved != _themeMode) {
      _themeMode = saved;
      notifyListeners();
    }
  }

  /// Applies [mode] immediately and saves it to disk.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _store.save(mode);
  }
}
