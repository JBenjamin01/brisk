import 'dart:math';

/// Household invitation codes: 8 characters from an alphabet without
/// look-alike symbols (no 0/O, 1/I/L), shown as `XXXX-XXXX`.
abstract final class JoinCode {
  static const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const length = 8;

  static String generate([Random? random]) {
    final rng = random ?? Random.secure();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => alphabet.codeUnitAt(rng.nextInt(alphabet.length)),
      ),
    );
  }

  /// Uppercases and strips separators, so "k7p2-qx9m " becomes "K7P2QX9M".
  static String normalize(String input) =>
      input.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static bool isValid(String input) {
    final code = normalize(input);
    return code.length == length && code.split('').every(alphabet.contains);
  }

  /// "K7P2QX9M" → "K7P2-QX9M".
  static String format(String code) {
    final normalized = normalize(code);
    if (normalized.length != length) return normalized;
    return '${normalized.substring(0, 4)}-${normalized.substring(4)}';
  }
}
