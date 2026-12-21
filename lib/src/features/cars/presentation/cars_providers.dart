import 'dart:async';

import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/data/car_repository_provider.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time, refreshed every minute so "today" and progress stay correct
/// while the app is open.
final nowProvider = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  final controller = StreamController<DateTime>()..add(clock.now());
  final timer = Timer.periodic(
    const Duration(minutes: 1),
    (_) => controller.add(clock.now()),
  );
  ref.onDispose(() {
    timer.cancel();
    unawaited(controller.close());
  });
  return controller.stream;
});

final carsProvider = StreamProvider<List<Car>>(
  (ref) => ref.watch(carRepositoryProvider).watchCars(),
);

/// Cars with their schedule, most urgent first.
final schedulesProvider = Provider<AsyncValue<List<CarSchedule>>>((ref) {
  final cars = ref.watch(carsProvider);
  final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
  return cars.whenData((cars) => CarSchedule.sorted(cars, now));
});
