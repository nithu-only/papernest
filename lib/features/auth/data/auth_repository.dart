import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

enum AuthType { none, pin, biometric, pinAndBiometric }

extension AuthTypeExt on AuthType {
  String get label {
    switch (this) {
      case AuthType.none:
        return 'None';
      case AuthType.pin:
        return 'PIN';
      case AuthType.biometric:
        return 'Biometric';
      case AuthType.pinAndBiometric:
        return 'PIN + Biometric';
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

final authTypeProvider = FutureProvider<AuthType>((ref) async {
  return ref.watch(authRepositoryProvider).getAuthType();
});

final appLockedProvider = StateProvider<bool>((ref) => true);

final biometricAvailableProvider = FutureProvider<bool>((ref) async {
  return ref.watch(authRepositoryProvider).canUseBiometrics();
});

class AuthRepository {
  static const _pinKey = 'vault_pin';
  static const _authTypeKey = 'vault_auth_type';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final _localAuth = LocalAuthentication();

  Future<bool> get isAuthEnabled async {
    final type = await getAuthType();
    return type != AuthType.none;
  }

  Future<AuthType> getAuthType() async {
    final val = await _storage.read(key: _authTypeKey);
    return AuthType.values.firstWhere(
      (t) => t.name == val,
      orElse: () => AuthType.none,
    );
  }

  Future<void> setAuthType(AuthType type) async {
    await _storage.write(key: _authTypeKey, value: type.name);
  }

  Future<void> setPin(String pin) async {
    await _storage.write(key: _pinKey, value: pin);
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: _pinKey);
    return stored == pin;
  }

  Future<bool> hasPin() async {
    final pin = await _storage.read(key: _pinKey);
    return pin != null && pin.isNotEmpty;
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _pinKey);
  }

  Future<void> disableAuth() async {
    await _storage.delete(key: _authTypeKey);
    await _storage.delete(key: _pinKey);
  }

  Future<bool> canUseBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } catch (_) {
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock PaperNest to access your documents',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
