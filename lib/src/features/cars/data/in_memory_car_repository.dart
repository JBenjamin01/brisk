import 'dart:async';

import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/core/ids.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:brisk/src/features/cars/domain/car_repository.dart';
import 'package:brisk/src/features/cars/domain/car_validation.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';

/// [CarRepository] kept in memory. Used for development and tests.
final class InMemoryCarRepository implements CarRepository {
  new({IdGenerator? ids, Iterable<Car> seed = const []})
    : _ids = ids ?? RandomIdGenerator() {
    for (final car in seed) {
      _cars[car.id] = car;
    }
  }

  final IdGenerator _ids;
  final _cars = <String, Car>{};
  final _starts = <String, List<StartRecord>>{};
  final _changes = StreamController<void>.broadcast(sync: true);

  Stream<T> _watch<T>(T Function() read) => Stream<T>.multi((controller) {
    controller.add(read());
    final sub = _changes.stream.listen((_) => controller.add(read()));
    controller.onCancel = sub.cancel;
  });

  void _notify() => _changes.add(null);

  Car _require(String carId) =>
      _cars[carId] ?? (throw NotFoundException('Car $carId does not exist'));

  @override
  Stream<List<Car>> watchCars() =>
      _watch(() => List.unmodifiable(_cars.values));

  @override
  Future<List<Car>> fetchCars() async => List.unmodifiable(_cars.values);

  @override
  Stream<List<StartRecord>> watchHistory(String carId, {int limit = 15}) =>
      _watch(
        () => List.unmodifiable(
          (_starts[carId] ?? const <StartRecord>[]).take(limit),
        ),
      );

  @override
  Future<Car> addCar({
    required String name,
    required int intervalDays,
    CarType type = Car.defaultType,
    CarColor color = Car.defaultColor,
  }) async {
    _validate(name: name, intervalDays: intervalDays);
    final car = Car(
      id: _ids.next(),
      name: CarValidation.normalizeName(name),
      intervalDays: intervalDays,
      type: type,
      color: color,
    );
    _cars[car.id] = car;
    _notify();
    return car;
  }

  @override
  Future<void> updateCar(
    String carId, {
    String? name,
    int? intervalDays,
    CarType? type,
    CarColor? color,
  }) async {
    final car = _require(carId);
    _validate(name: name, intervalDays: intervalDays);
    _cars[carId] = car.copyWith(
      name: name == null ? null : CarValidation.normalizeName(name),
      intervalDays: intervalDays,
      type: type,
      color: color,
    );
    _notify();
  }

  @override
  Future<void> deleteCar(String carId) async {
    _require(carId);
    _cars.remove(carId);
    _starts.remove(carId);
    _notify();
  }

  @override
  Future<StartRecord> recordStart(
    String carId, {
    required DateTime at,
    required String by,
  }) async {
    final car = _require(carId);
    final record = StartRecord(
      id: _ids.next(),
      carId: carId,
      startedAt: at,
      startedBy: by,
    );
    final history = _starts.putIfAbsent(carId, () => [])
      ..add(record)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    final previous = car.lastStartedAt;
    final latest = history.first;
    if (previous == null || latest.startedAt.isAfter(previous)) {
      _cars[carId] = car.copyWith(
        lastStartedAt: () => latest.startedAt,
        lastStartedBy: () => latest.startedBy,
      );
    }
    _notify();
    return record;
  }

  @override
  Future<void> deleteStart(String carId, String startId) async {
    final car = _require(carId);
    final history = (_starts[carId] ?? [])..removeWhere((s) => s.id == startId);
    final latest = history.isEmpty ? null : history.first;
    _cars[carId] = car.copyWith(
      lastStartedAt: () => latest?.startedAt,
      lastStartedBy: () => latest?.startedBy,
    );
    _notify();
  }

  /// Releases the change stream.
  Future<void> dispose() => _changes.close();

  static void _validate({String? name, int? intervalDays}) {
    if (name != null && CarValidation.validateName(name) != null) {
      throw ValidationException('Invalid car name: "$name"');
    }
    if (intervalDays != null && !CarValidation.isValidInterval(intervalDays)) {
      throw ValidationException('Interval out of range: $intervalDays');
    }
  }
}
