import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_validation.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final startedAt = DateTime(2026, 4, 1, 9);
  final car = Car(
    id: 'c1',
    name: 'Pickup',
    intervalDays: 3,
    lastStartedAt: startedAt,
    lastStartedBy: 'Ana',
  );

  group('Car', () {
    test('value equality', () {
      final same = Car(
        id: 'c1',
        name: 'Pickup',
        intervalDays: 3,
        lastStartedAt: startedAt,
        lastStartedBy: 'Ana',
      );
      expect(car, same);
      expect(car.hashCode, same.hashCode);
      expect(car, isNot(car.copyWith(name: 'Sedan')));
    });

    test('copyWith keeps unspecified fields', () {
      final renamed = car.copyWith(name: 'Red pickup', intervalDays: 5);
      expect(renamed.id, 'c1');
      expect(renamed.name, 'Red pickup');
      expect(renamed.intervalDays, 5);
      expect(renamed.lastStartedAt, startedAt);
      expect(renamed.lastStartedBy, 'Ana');
    });

    test('copyWith can clear nullable fields', () {
      final cleared = car.copyWith(
        lastStartedAt: () => null,
        lastStartedBy: () => null,
      );
      expect(cleared.lastStartedAt, isNull);
      expect(cleared.lastStartedBy, isNull);
      expect(cleared.hasBeenStarted, isFalse);
      expect(car.hasBeenStarted, isTrue);
    });

    test('toString is readable', () {
      expect(car.toString(), contains('Pickup'));
    });
  });

  group('StartRecord', () {
    test('value equality', () {
      final a = StartRecord(
        id: 's1',
        carId: 'c1',
        startedAt: startedAt,
        startedBy: 'Ana',
      );
      final b = StartRecord(
        id: 's1',
        carId: 'c1',
        startedAt: startedAt,
        startedBy: 'Ana',
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('s1'));
    });
  });

  group('CarValidation', () {
    test('normalizes whitespace in names', () {
      expect(CarValidation.normalizeName('  Gray   pickup '), 'Gray pickup');
    });

    test('validates names', () {
      expect(CarValidation.validateName('Sedan'), isNull);
      expect(CarValidation.validateName('   '), CarNameError.empty);
      expect(
        CarValidation.validateName('x' * (Car.maxNameLength + 1)),
        CarNameError.tooLong,
      );
      expect(CarValidation.validateName('x' * Car.maxNameLength), isNull);
    });

    test('validates intervals', () {
      expect(CarValidation.validateInterval('3'), isNull);
      expect(CarValidation.validateInterval(' 60 '), isNull);
      expect(CarValidation.validateInterval('0'), IntervalError.outOfRange);
      expect(CarValidation.validateInterval('61'), IntervalError.outOfRange);
      expect(CarValidation.validateInterval('abc'), IntervalError.notANumber);
      expect(CarValidation.validateInterval(''), IntervalError.notANumber);
    });
  });
}
