import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';

/// Persistence contract for the cars of the current household.
///
/// Implementations must keep `Car.lastStartedAt` / `lastStartedBy` equal to
/// the most recent [StartRecord] of that car.
abstract interface class CarRepository {
  /// Emits the full list of cars now and after every change.
  Stream<List<Car>> watchCars();

  /// Reads the cars once, preferring fresh server data when online.
  /// Used by background work that cannot keep a listener open.
  Future<List<Car>> fetchCars();

  /// Emits the latest [limit] starts of a car, newest first.
  Stream<List<StartRecord>> watchHistory(String carId, {int limit = 15});

  /// Throws `ValidationException` when name or interval break the rules.
  Future<Car> addCar({
    required String name,
    required int intervalDays,
    CarType type = Car.defaultType,
    CarColor color = Car.defaultColor,
  });

  /// Updates only the fields that are given.
  Future<void> updateCar(
    String carId, {
    String? name,
    int? intervalDays,
    CarType? type,
    CarColor? color,
  });

  /// Deletes the car, its history, its maintenance log and reminders.
  Future<void> deleteCar(String carId);

  /// Records a start at [at] (may be in the past). The car's last start only
  /// moves forward: an older back-dated start is added to history only.
  Future<StartRecord> recordStart(
    String carId, {
    required DateTime at,
    required String by,
  });

  /// Removes a start (undo or correction) and recomputes the car's last start
  /// from the remaining history.
  Future<void> deleteStart(String carId, String startId);
}
