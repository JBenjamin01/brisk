import 'dart:async';

import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/core/ids.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';

/// [MaintenanceRepository] kept in memory. Used for tests.
final class InMemoryMaintenanceRepository implements MaintenanceRepository {
  new({IdGenerator? ids, Iterable<ServiceRecord> seed = const []})
    : _ids = ids ?? RandomIdGenerator() {
    for (final record in seed) {
      _services[record.id] = record;
    }
  }

  final IdGenerator _ids;
  final _services = <String, ServiceRecord>{};
  final _changes = StreamController<void>.broadcast(sync: true);

  List<ServiceRecord> get _newestFirst => List.unmodifiable(
    _services.values.toList()..sort((a, b) => b.doneAt.compareTo(a.doneAt)),
  );

  void _notify() => _changes.add(null);

  @override
  Stream<List<ServiceRecord>> watchServices() =>
      Stream<List<ServiceRecord>>.multi((controller) {
        controller.add(_newestFirst);
        final sub = _changes.stream.listen((_) => controller.add(_newestFirst));
        controller.onCancel = sub.cancel;
      });

  @override
  Future<List<ServiceRecord>> fetchServices() async => _newestFirst;

  @override
  Future<ServiceRecord> addService(
    String carId,
    ServiceDraft draft, {
    required String by,
  }) async {
    final record = ServiceRecord(
      id: _ids.next(),
      carId: carId,
      kind: draft.kind,
      doneAt: draft.doneAt,
      by: by,
      odometerKm: draft.odometerKm,
      cost: draft.cost,
      note: ServiceValidation.cleanNote(draft.note),
    );
    await restoreService(record);
    return record;
  }

  @override
  Future<void> restoreService(ServiceRecord record) async {
    if (!ServiceValidation.isValidOdometer(record.odometerKm) ||
        !ServiceValidation.isValidCost(record.cost) ||
        !ServiceValidation.isValidNote(record.note)) {
      throw ValidationException('Invalid service entry: $record');
    }
    _services[record.id] = record;
    _notify();
  }

  @override
  Future<void> deleteService(String serviceId) async {
    _services.remove(serviceId);
    _notify();
  }

  Future<void> dispose() => _changes.close();
}
