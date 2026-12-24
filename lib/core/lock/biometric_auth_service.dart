import 'package:local_auth/local_auth.dart';

/// Outcome of an authentication attempt.
enum AuthStatus {
  authenticated,
  cancelled,
  unavailable,
  error,
}

/// Structured result returned by [BiometricAuthService.authenticate].
class AuthOutcome {
  const AuthOutcome({required this.status, this.message});

  final AuthStatus status;
  final String? message;

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

/// Contract allowing tests to fake biometric authentication cleanly.
abstract interface class AuthProvider {
  Future<AuthOutcome> authenticate();
}

/// Wraps `local_auth` v3.x for fingerprint, face, or device PIN/pattern fallback.
class BiometricAuthService implements AuthProvider {
  BiometricAuthService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<AuthOutcome> authenticate() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheckBiometrics = await _auth.canCheckBiometrics;

      if (!isSupported && !canCheckBiometrics) {
        return const AuthOutcome(
          status: AuthStatus.unavailable,
          message:
              'No fingerprint, face unlock, or screen lock is set up on this device. '
              'Please configure a device lock in Android Settings to unlock securely.',
        );
      }

      // biometricOnly: false allows Android PIN/pattern/password fallback when
      // biometrics are unavailable or fail.
      final didAuthenticate = await _auth.authenticate(
        localizedReason: 'Unlock Personal Phone App to view your private entries',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (didAuthenticate) {
        return const AuthOutcome(status: AuthStatus.authenticated);
      }
      return const AuthOutcome(
        status: AuthStatus.cancelled,
        message: 'Authentication cancelled. Tap Unlock to try again.',
      );
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.noBiometricHardware ||
          e.code == LocalAuthExceptionCode.noBiometricsEnrolled ||
          e.code == LocalAuthExceptionCode.noCredentialsSet) {
        return const AuthOutcome(
          status: AuthStatus.unavailable,
          message:
              'Biometrics or screen lock are not configured on this device. '
              'Enable fingerprint, face unlock, or a PIN in Android Settings.',
        );
      }
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled) {
        return const AuthOutcome(
          status: AuthStatus.cancelled,
          message: 'Authentication cancelled. Tap Unlock to try again.',
        );
      }
      return AuthOutcome(
        status: AuthStatus.error,
        message: e.description ?? 'Could not authenticate. Please try again.',
      );
    } catch (_) {
      return const AuthOutcome(
        status: AuthStatus.error,
        message: 'Unexpected authentication error. Please try again.',
      );
    }
  }
}
