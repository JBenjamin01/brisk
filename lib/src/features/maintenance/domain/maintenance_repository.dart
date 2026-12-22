import 'package:brisk/src/features/maintenance/domain/service_record.dart';

/// Persistence contract for the maintenance log of the current household.
abstract interface class MaintenanceRepository {
  /// Every entry of the household, newest first, now and after each change.
  Stream<List<ServiceRecord>> watchServices();

  /// Reads every entry once, newest first. Used by background work.
  Future<List<ServiceRecord>> fetchServices();

  /// Throws `ValidationException` when a value is out of range.
  Future<ServiceRecord> addService(
    String carId,
    ServiceDraft draft, {
    required String by,
  });

  /// Puts back a deleted entry with its original id (undo).
  Future<void> restoreService(ServiceRecord record);

  Future<void> deleteService(String serviceId);
}
