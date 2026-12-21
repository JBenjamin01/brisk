import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/data/in_memory_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The cars repository of the current household.
///
/// Uses the in-memory implementation until the Firestore one is wired in.
final carRepositoryProvider = Provider<CarRepository>((ref) {
  final repository = InMemoryCarRepository(ids: ref.watch(idGeneratorProvider));
  ref.onDispose(repository.dispose);
  return repository;
});
