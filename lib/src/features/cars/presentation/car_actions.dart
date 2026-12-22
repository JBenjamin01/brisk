import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/data/car_repository_provider.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_repository.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';
import 'package:brisk/src/features/cars/presentation/car_form_sheet.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Display name of the person using this device, as chosen in onboarding.
final currentMemberNameProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.value?.displayName)),
);

/// User-initiated operations on cars.
final class CarActions {
  const new(this._repository, this._clock, this._memberName);

  final CarRepository _repository;
  final Clock _clock;
  final String? Function() _memberName;

  /// Records that [carId] was started right now by the current member.
  Future<StartRecord> startNow(String carId) => startAt(carId, _clock.now());

  /// Records a start at a specific moment (back-dated corrections).
  Future<StartRecord> startAt(String carId, DateTime at) =>
      _repository.recordStart(carId, at: at, by: _memberName()?.trim() ?? '');

  Future<Car> addCar(CarFormResult form) => _repository.addCar(
    name: form.name,
    intervalDays: form.intervalDays,
    type: form.type,
    color: form.color,
  );

  Future<void> updateCar(String carId, CarFormResult form) =>
      _repository.updateCar(
        carId,
        name: form.name,
        intervalDays: form.intervalDays,
        type: form.type,
        color: form.color,
      );

  Future<void> deleteCar(String carId) => _repository.deleteCar(carId);

  /// Reverts a start, e.g. from the undo snackbar.
  Future<void> undoStart(StartRecord record) =>
      _repository.deleteStart(record.carId, record.id);
}

final carActionsProvider = Provider<CarActions>(
  (ref) => CarActions(
    ref.watch(carRepositoryProvider),
    ref.watch(clockProvider),
    () => ref.read(currentMemberNameProvider),
  ),
);
