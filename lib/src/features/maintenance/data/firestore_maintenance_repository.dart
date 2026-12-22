import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// [MaintenanceRepository] backed by `households/{householdId}/services` and
/// `servicePlans`.
///
/// One collection for the whole household, each entry tagged with its car:
/// a single listener feeds every screen and the reminders, and a family
/// logs a few entries a month at most. See docs/architecture/data-model.md.
final class FirestoreMaintenanceRepository implements MaintenanceRepository {
  new(this._db, {required this.householdId, required this.uid});

  final FirebaseFirestore _db;
  final String householdId;

  /// Firebase user id of this device, stored on each entry (required by rules).
  final String uid;

  CollectionReference<Map<String, dynamic>> get _services =>
      _db.collection('households/$householdId/services');

  CollectionReference<Map<String, dynamic>> get _plans =>
      _db.collection('households/$householdId/servicePlans');

  Query<Map<String, dynamic>> get _newestFirst =>
      _services.orderBy('doneAt', descending: true);

  @override
  Stream<List<ServiceRecord>> watchServices() => _newestFirst.snapshots().map(
    (snap) => [for (final doc in snap.docs) ?_recordFrom(doc.id, doc.data())],
  );

  @override
  Future<List<ServiceRecord>> fetchServices() async {
    final snap = await _guard(_newestFirst.get());
    return [for (final doc in snap.docs) ?_recordFrom(doc.id, doc.data())];
  }

  @override
  Future<ServiceRecord> addService(
    String carId,
    ServiceDraft draft, {
    required String by,
  }) async {
    final record = _validated(
      ServiceRecord(
        id: _services.doc().id,
        carId: carId,
        kind: draft.kind,
        doneAt: draft.doneAt,
        by: by,
        odometerKm: draft.odometerKm,
        cost: draft.cost,
        note: draft.note,
      ),
    );
    await _write(record);
    return record;
  }

  @override
  Future<void> restoreService(ServiceRecord record) =>
      _write(_validated(record));

  @override
  Future<void> deleteService(String serviceId) =>
      _guard(_services.doc(serviceId).delete());

  @override
  Stream<List<ServicePlan>> watchPlans() => _plans.snapshots().map(
    (snap) => [for (final doc in snap.docs) ?_planFrom(doc.data())],
  );

  @override
  Future<List<ServicePlan>> fetchPlans() async {
    final snap = await _guard(_plans.get());
    return [for (final doc in snap.docs) ?_planFrom(doc.data())];
  }

  @override
  Future<void> savePlan(ServicePlan plan) async {
    if (!ServicePlan.isValidMonths(plan.everyMonths) ||
        !ServicePlan.isValidKm(plan.everyKm)) {
      throw ValidationException('Invalid plan: $plan');
    }
    await _guard(
      _plans.doc(plan.id).set({
        'carId': plan.carId,
        'kind': plan.kind.name,
        'everyMonths': plan.everyMonths,
        'everyKm': plan.everyKm,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> deletePlan(String carId, ServiceKind kind) =>
      _guard(_plans.doc(ServicePlan.idFor(carId, kind)).delete());

  Future<void> _write(ServiceRecord record) => _guard(
    _services.doc(record.id).set({
      'carId': record.carId,
      'kind': record.kind.name,
      'doneAt': Timestamp.fromDate(record.doneAt),
      'odometerKm': record.odometerKm,
      'cost': record.cost,
      'note': record.note,
      'by': record.by,
      'uid': uid,
      'recordedAt': FieldValue.serverTimestamp(),
    }),
  );

  static ServiceRecord _validated(ServiceRecord record) {
    final note = ServiceValidation.cleanNote(record.note);
    if (!ServiceValidation.isValidOdometer(record.odometerKm) ||
        !ServiceValidation.isValidCost(record.cost) ||
        !ServiceValidation.isValidNote(note)) {
      throw ValidationException('Invalid service entry: $record');
    }
    return ServiceRecord(
      id: record.id,
      carId: record.carId,
      kind: record.kind,
      doneAt: record.doneAt,
      by: record.by.trim(),
      odometerKm: record.odometerKm,
      cost: record.cost,
      note: note,
    );
  }

  static ServicePlan? _planFrom(Map<String, dynamic> data) {
    final kind = _kind(data['kind']);
    final months = (data['everyMonths'] as num?)?.toInt();
    final km = (data['everyKm'] as num?)?.toInt();
    if (kind == null || (months == null && km == null)) return null;
    return ServicePlan(
      carId: data['carId'] as String? ?? '',
      kind: kind,
      everyMonths: months,
      everyKm: km,
    );
  }

  static ServiceKind? _kind(Object? name) =>
      ServiceKind.values.where((kind) => kind.name == name).firstOrNull;

  /// `null` for an entry of a kind this version does not know (written by a
  /// newer app), so it is skipped instead of shown as something else.
  static ServiceRecord? _recordFrom(String id, Map<String, dynamic> data) {
    final kind = _kind(data['kind']);
    final doneAt = data['doneAt'];
    if (kind == null || doneAt is! Timestamp) return null;
    return ServiceRecord(
      id: id,
      carId: data['carId'] as String? ?? '',
      kind: kind,
      doneAt: doneAt.toDate(),
      by: data['by'] as String? ?? '',
      odometerKm: (data['odometerKm'] as num?)?.toInt(),
      cost: (data['cost'] as num?)?.toDouble(),
      note: data['note'] as String?,
    );
  }

  static Future<T> _guard<T>(Future<T> operation) async {
    try {
      return await operation;
    } on FirebaseException catch (e) {
      throw StorageException(e.message ?? e.code, cause: e);
    }
  }
}
