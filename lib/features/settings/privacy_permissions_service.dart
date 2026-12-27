import 'package:flutter/services.dart';

class PrivacyPermissionsService {
  static const _channel = MethodChannel('personal_phone_app/usage_stats');

  Future<Map<String, bool>> readStatuses() async {
    final result = await _channel.invokeMapMethod<String, bool>(
      'getPermissionStatuses',
    );
    return result ?? const {};
  }

  Future<void> openSettings(String permission) =>
      _channel.invokeMethod<void>('open${permission}Settings');
}
