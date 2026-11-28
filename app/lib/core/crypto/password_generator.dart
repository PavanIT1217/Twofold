import 'package:sodium/sodium_sumo.dart';

enum PasswordStrength {
  weak('Weak', 0.25),
  fair('Fair', 0.5),
  good('Good', 0.75),
  strong('Strong', 1.0);

  const PasswordStrength(this.label, this.progress);

  final String label;
  final double progress;
}

/// Evaluates master-password strength based on length and character variety.
PasswordStrength evaluatePasswordStrength(String password) {
  if (password.length < 10 || RegExp(r'^(.)\1*$').hasMatch(password)) {
    return PasswordStrength.weak;
  }
  var variety = 0;
  if (RegExp(r'[a-z]').hasMatch(password)) variety++;
  if (RegExp(r'[A-Z]').hasMatch(password)) variety++;
  if (RegExp(r'[0-9]').hasMatch(password)) variety++;
  if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) variety++;

  // Long passphrases (18+ chars) are strong even with lower symbol variety.
  if (password.length >= 18 && variety >= 2) return PasswordStrength.strong;
  if (password.length >= 14 && variety >= 3) return PasswordStrength.strong;
  if (password.length >= 12 && variety >= 2) return PasswordStrength.good;
  return PasswordStrength.fair;
}

/// Generates high-entropy passwords using libsodium's CSPRNG.
class PasswordGenerator {
  PasswordGenerator(this._sodium);

  final SodiumSumo _sodium;

  static const _lower = 'abcdefghijkmnopqrstuvwxyz';
  static const _upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const _digits = '23456789';
  static const _symbols = '!@#\$%^&*-_=+?';
  static const _all = '$_lower$_upper$_digits$_symbols';

  /// Generates a random password of [length] characters (at least 8),
  /// guaranteed to include lowercase, uppercase, digits, and symbols.
  String generate({int length = 20}) {
    final targetLength = length < 8 ? 8 : length;
    final chars = <String>[
      _pick(_lower),
      _pick(_upper),
      _pick(_digits),
      _pick(_symbols),
      for (var i = 4; i < targetLength; i++) _pick(_all),
    ];
    // Fisher-Yates shuffle with unbiased libsodium uniform RNG.
    for (var i = chars.length - 1; i > 0; i--) {
      final j = _sodium.randombytes.uniform(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }
    return chars.join();
  }

  String _pick(String alphabet) =>
      alphabet[_sodium.randombytes.uniform(alphabet.length)];
}
