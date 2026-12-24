import 'package:flutter/widgets.dart';

import 'biometric_auth_service.dart';

/// Tracks whether the app is locked and enforces the 60-second background
/// auto-lock rule specified in `docs/spec.md` section 8.6.
class LockController extends ChangeNotifier {
  LockController({
    required this._authProvider,
    this.autoLockDuration = const Duration(seconds: 60),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AuthProvider _authProvider;
  final Duration autoLockDuration;
  final DateTime Function() _clock;

  bool _isLocked = true;
  bool _isAuthenticating = false;
  bool _isUnavailable = false;
  String? _statusMessage;
  DateTime? _backgroundedAt;

  bool get isLocked => _isLocked;
  bool get isAuthenticating => _isAuthenticating;
  bool get isUnavailable => _isUnavailable;
  String? get statusMessage => _statusMessage;

  /// Triggers the system biometric (or device credential fallback) prompt.
  Future<void> unlock() async {
    if (_isAuthenticating || !_isLocked) return;

    _isAuthenticating = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final outcome = await _authProvider.authenticate();
      _isUnavailable = outcome.status == AuthStatus.unavailable;

      if (outcome.isAuthenticated) {
        _isLocked = false;
        _backgroundedAt = null;
        _statusMessage = null;
      } else {
        _statusMessage = outcome.message;
      }
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  /// Manually locks the app immediately.
  void lockNow() {
    _isLocked = true;
    _backgroundedAt = null;
    _statusMessage = null;
    notifyListeners();
  }

  /// Updates the background timer based on Android lifecycle changes.
  ///
  /// Only `paused` / `hidden` mark background entry so brief `inactive` states
  /// caused by system biometric prompts do not falsely lock the app.
  void handleLifecycleState(AppLifecycleState state) {
    if (_isAuthenticating) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedAt ??= _clock();
      case AppLifecycleState.resumed:
        final leftAt = _backgroundedAt;
        _backgroundedAt = null;
        if (leftAt != null && !_isLocked) {
          final elapsed = _clock().difference(leftAt);
          if (elapsed >= autoLockDuration) {
            _isLocked = true;
            _statusMessage = 'Locked after being in the background.';
            notifyListeners();
          }
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }
}
