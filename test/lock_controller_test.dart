import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/core/lock/biometric_auth_service.dart';
import 'package:personal_phone_app/core/lock/lock_controller.dart';

class _FakeAuthProvider implements AuthProvider {
  AuthOutcome nextOutcome = const AuthOutcome(status: AuthStatus.authenticated);

  @override
  Future<AuthOutcome> authenticate() async => nextOutcome;
}

void main() {
  test('starts locked and unlocks on successful authentication', () async {
    final auth = _FakeAuthProvider();
    final controller = LockController(authProvider: auth);

    expect(controller.isLocked, isTrue);
    await controller.unlock();
    expect(controller.isLocked, isFalse);
    expect(controller.statusMessage, isNull);
  });

  test('stays locked with fallback message when biometrics unavailable', () async {
    final auth = _FakeAuthProvider()
      ..nextOutcome = const AuthOutcome(
        status: AuthStatus.unavailable,
        message: 'Set up a screen lock.',
      );
    final controller = LockController(authProvider: auth);

    await controller.unlock();
    expect(controller.isLocked, isTrue);
    expect(controller.isUnavailable, isTrue);
    expect(controller.statusMessage, 'Set up a screen lock.');
  });

  test('does not re-lock before 60 seconds in background', () async {
    var now = DateTime(2026, 12, 24, 10, 0, 0);
    final controller = LockController(
      authProvider: _FakeAuthProvider(),
      clock: () => now,
    );
    await controller.unlock();

    controller.handleLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 59));
    controller.handleLifecycleState(AppLifecycleState.resumed);

    expect(controller.isLocked, isFalse);
  });

  test('re-locks after 60 seconds or more in background', () async {
    var now = DateTime(2026, 12, 24, 10, 0, 0);
    final controller = LockController(
      authProvider: _FakeAuthProvider(),
      clock: () => now,
    );
    await controller.unlock();

    controller.handleLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 60));
    controller.handleLifecycleState(AppLifecycleState.resumed);

    expect(controller.isLocked, isTrue);
  });

  test('ignores brief inactive state from system dialogs', () async {
    var now = DateTime(2026, 12, 24, 10, 0, 0);
    final controller = LockController(
      authProvider: _FakeAuthProvider(),
      clock: () => now,
    );
    await controller.unlock();

    controller.handleLifecycleState(AppLifecycleState.inactive);
    now = now.add(const Duration(minutes: 2));
    controller.handleLifecycleState(AppLifecycleState.resumed);

    expect(controller.isLocked, isFalse);
  });
}
