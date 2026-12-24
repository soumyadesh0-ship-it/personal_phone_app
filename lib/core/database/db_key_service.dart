import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages the 256-bit database encryption key using Android Keystore-backed
/// secure storage (`flutter_secure_storage`). The key is never hardcoded.
class DbKeyService {
  DbKeyService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                migrateOnAlgorithmChange: true,
              ),
            );

  static const String _storageKey = 'personal_phone_app_db_key_v1';
  static const int _keyByteLength = 32; // 256-bit key
  static final RegExp _hexPattern = RegExp(r'^[0-9a-f]{64}$');

  final FlutterSecureStorage _storage;

  /// Returns the existing 64-character hex encryption key, or generates and
  /// securely persists a new one on first launch.
  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: _storageKey);
    if (existing != null) {
      if (!_hexPattern.hasMatch(existing)) {
        throw const FormatException(
          'Stored database key is corrupted or has an invalid format.',
        );
      }
      return existing;
    }

    final generated = generateSecureHexKey();
    await _storage.write(key: _storageKey, value: generated);
    return generated;
  }

  /// Generates a cryptographically secure 256-bit random key as lowercase hex.
  static String generateSecureHexKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(_keyByteLength, (_) => random.nextInt(256));
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}
