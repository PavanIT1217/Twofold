import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../core/crypto/bytes.dart';

/// Outcome of attempting to unlock with biometrics.
enum BiometricOutcome {
  /// Secret key released and identity unlocked.
  unlocked,

  /// User dismissed the biometric prompt or chose "Use master password".
  cancelled,

  /// Hardware key was invalidated (e.g., new fingerprint/face enrolled) or
  /// removed; the user must unlock with their master password and re-enable.
  invalidated,

  /// Biometrics are unavailable or failed for another device reason.
  unavailable,
}

class BiometricReadResult {
  const BiometricReadResult(this.outcome, [this.secret]);

  final BiometricOutcome outcome;
  final Uint8List? secret;
}

/// Keeps this phone's identity secret key in the phone's secure hardware
/// (Android Keystore / iOS Keychain), released only after a fingerprint or
/// face check. Enrolling a new fingerprint invalidates it, and the master
/// password is needed again.
class BiometricUnlock {
  static const _key = 'twofold_identity_key';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      requireBiometricsPerOperation: true,
      biometricType: AndroidBiometricType.strongBiometricOnly,
      biometricPromptTitle: 'Unlock Twofold',
      biometricPromptNegativeButton: 'Use master password',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
      accessControlFlags: [AccessControlFlag.biometryCurrentSet],
    ),
  );

  Future<bool> get available async {
    try {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported() || !await auth.canCheckBiometrics) {
        return false;
      }
      final enrolled = await auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } on Object {
      return false;
    }
  }

  /// What people call this phone's biometrics, e.g. "Face ID".
  Future<String> get displayName async {
    final apple = !kIsWeb && (Platform.isIOS || Platform.isMacOS);
    try {
      final types = await LocalAuthentication().getAvailableBiometrics();
      if (apple) {
        if (types.contains(BiometricType.iris)) return 'Optic ID';
        if (types.contains(BiometricType.fingerprint)) return 'Touch ID';
        return 'Face ID';
      }
      if (types.contains(BiometricType.face) &&
          !types.contains(BiometricType.fingerprint)) {
        return 'Face Unlock';
      }
      return 'Fingerprint';
    } on Object {
      return apple ? 'Face ID' : 'Fingerprint';
    }
  }

  /// Stores the secret key behind biometrics.
  Future<void> enable(List<int> secretKey) async {
    final copy = Uint8List.fromList(secretKey);
    try {
      await _storage.write(key: _key, value: toBase64(copy));
    } finally {
      wipe(copy);
    }
  }

  /// Reads the secret key after a biometric check, classifying cancellations
  /// separately from key invalidations so the UI can explain what happened.
  Future<BiometricReadResult> readResult() async {
    try {
      final value = await _storage.read(key: _key);
      if (value == null) {
        return const BiometricReadResult(BiometricOutcome.invalidated);
      }
      return BiometricReadResult(BiometricOutcome.unlocked, fromBase64(value));
    } on PlatformException catch (e) {
      final text = '${e.code} ${e.message ?? ''}'.toLowerCase();
      if (text.contains('cancel') ||
          text.contains('negative') ||
          text.contains('user_cancel') ||
          text.contains('-128')) {
        return const BiometricReadResult(BiometricOutcome.cancelled);
      }
      if (text.contains('invalidated') ||
          text.contains('badpadding') ||
          text.contains('not found') ||
          text.contains('-25300') ||
          text.contains('permanently')) {
        return const BiometricReadResult(BiometricOutcome.invalidated);
      }
      return const BiometricReadResult(BiometricOutcome.unavailable);
    } on Object {
      return const BiometricReadResult(BiometricOutcome.unavailable);
    }
  }

  /// Returns the secret key after a successful check, or null if not released.
  Future<Uint8List?> read() async => (await readResult()).secret;

  Future<void> disable() async {
    try {
      await _storage.delete(key: _key);
    } on Object {
      // Nothing stored.
    }
  }
}
