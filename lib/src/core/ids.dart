import 'dart:math';

/// Generates random, URL-safe identifiers.
abstract interface class IdGenerator {
  String next();
}

final class RandomIdGenerator implements IdGenerator {
  new({Random? random}) : _random = random ?? Random.secure();

  static const _alphabet =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  static const length = 20;

  final Random _random;

  @override
  String next() => String.fromCharCodes(
    Iterable.generate(
      length,
      (_) => _alphabet.codeUnitAt(_random.nextInt(_alphabet.length)),
    ),
  );
}
