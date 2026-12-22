import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/cars/presentation/car_actions.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/maintenance/data/firestore_maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Maintenance log of the current household. Only available inside one.
final maintenanceRepositoryProvider = Provider<MaintenanceRepository>((ref) {
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId == null) {
    throw StateError('Maintenance is only available inside a household');
  }
  return FirestoreMaintenanceRepository(
    ref.watch(firestoreProvider),
    householdId: householdId,
    uid: ref.watch(currentUidProvider).requireValue,
  );
});

/// Every entry of the household, newest first.
final servicesProvider = StreamProvider<List<ServiceRecord>>(
  (ref) => ref.watch(maintenanceRepositoryProvider).watchServices(),
);

/// Entries of one car, newest first.
final ProviderFamily<AsyncValue<List<ServiceRecord>>, String>
carServicesProvider = Provider.family<AsyncValue<List<ServiceRecord>>, String>(
  (ref, carId) => ref
      .watch(servicesProvider)
      .whenData(
        (services) => [
          for (final service in services)
            if (service.carId == carId) service,
        ],
      ),
);

/// User-initiated operations on the maintenance log.
final class MaintenanceActions {
  const new(this._repository, this._memberName);

  final MaintenanceRepository _repository;
  final String? Function() _memberName;

  Future<ServiceRecord> log(String carId, ServiceDraft draft) =>
      _repository.addService(carId, draft, by: _memberName()?.trim() ?? '');

  Future<void> delete(ServiceRecord record) =>
      _repository.deleteService(record.id);

  /// Puts back an entry deleted by mistake (undo snackbar).
  Future<void> restore(ServiceRecord record) =>
      _repository.restoreService(record);
}

final maintenanceActionsProvider = Provider<MaintenanceActions>(
  (ref) => MaintenanceActions(
    ref.watch(maintenanceRepositoryProvider),
    () => ref.read(currentMemberNameProvider),
  ),
);
