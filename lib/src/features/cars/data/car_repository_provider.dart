import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/cars/data/firestore_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car_repository.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The cars repository of the current household.
///
/// Only available while the device belongs to a household; the router keeps
/// screens that use it out of reach otherwise.
final carRepositoryProvider = Provider<CarRepository>((ref) {
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId == null) {
    throw StateError('Cars are only available inside a household');
  }
  return FirestoreCarRepository(
    ref.watch(firestoreProvider),
    householdId: householdId,
    uid: ref.watch(currentUidProvider).requireValue,
  );
});
