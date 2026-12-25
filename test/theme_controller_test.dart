import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/theme/theme_controller.dart';

void main() {
  test('defaults to system mode and persists light, dark, and system across restarts',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('ppa_theme_test_');
    try {
      final store1 = FileThemePreferenceStore(
        directoryProvider: () async => tempDir,
      );
      final controller1 = ThemeController(store: store1);
      await controller1.loadPreference();
      expect(controller1.themeMode, ThemeMode.system);

      await controller1.setThemeMode(ThemeMode.dark);
      expect(controller1.themeMode, ThemeMode.dark);

      // Simulate cold restart with a brand-new controller instance.
      final controller2 = ThemeController(
        store: FileThemePreferenceStore(directoryProvider: () async => tempDir),
      );
      await controller2.loadPreference();
      expect(controller2.themeMode, ThemeMode.dark);

      await controller2.setThemeMode(ThemeMode.light);

      final controller3 = ThemeController(
        store: FileThemePreferenceStore(directoryProvider: () async => tempDir),
      );
      await controller3.loadPreference();
      expect(controller3.themeMode, ThemeMode.light);

      await controller3.setThemeMode(ThemeMode.system);

      final controller4 = ThemeController(
        store: FileThemePreferenceStore(directoryProvider: () async => tempDir),
      );
      await controller4.loadPreference();
      expect(controller4.themeMode, ThemeMode.system);
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
