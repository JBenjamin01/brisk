import 'package:brisk/src/features/cars/domain/car.dart';

enum CarNameError { empty, tooLong }

enum IntervalError { notANumber, outOfRange }

/// Input rules for cars, shared by forms and repositories.
abstract final class CarValidation {
  static String normalizeName(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  static CarNameError? validateName(String raw) {
    final name = normalizeName(raw);
    if (name.isEmpty) return CarNameError.empty;
    if (name.length > Car.maxNameLength) return CarNameError.tooLong;
    return null;
  }

  static IntervalError? validateInterval(String raw) {
    final value = int.tryParse(raw.trim());
    if (value == null) return IntervalError.notANumber;
    if (!isValidInterval(value)) return IntervalError.outOfRange;
    return null;
  }

  static bool isValidInterval(int days) =>
      days >= Car.minIntervalDays && days <= Car.maxIntervalDays;
}
