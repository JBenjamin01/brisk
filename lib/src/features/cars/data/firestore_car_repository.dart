import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:brisk/src/features/cars/domain/car_repository.dart';
import 'package:brisk/src/features/cars/domain/car_validation.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// [CarRepository] backed by `households/{householdId}/cars` in Firestore.
///
/// Writes go through batches so they work offline and sync later.
/// See docs/architecture/data-model.md.
final class FirestoreCarRepository implements CarRepository {
  new(this._db, {required this.householdId, required this.uid});

  final FirebaseFirestore _db;
  final String householdId;

  /// Firebase user id of this device, stored on each start (required by rules).
  final String uid;

  CollectionReference<Map<String, dynamic>> get _cars =>
      _db.collection('households/$householdId/cars');

  CollectionReference<Map<String, dynamic>> _starts(String carId) =>
      _cars.doc(carId).collection('starts');

  @override
  Stream<List<Car>> watchCars() => _cars.snapshots().map(
    (snap) => [for (final doc in snap.docs) _carFrom(doc.id, doc.data())],
  );

  @override
  Future<List<Car>> fetchCars() async {
    final snap = await _guard(_cars.get());
    return [for (final doc in snap.docs) _carFrom(doc.id, doc.data())];
  }

  @override
  Stream<List<StartRecord>> watchHistory(String carId, {int limit = 15}) =>
      _starts(carId)
          .orderBy('startedAt', descending: true)
          .limit(limit)
          .snapshots()
          .map(
            (snap) => [
              for (final doc in snap.docs)
                _startFrom(carId, doc.id, doc.data()),
            ],
          );

  @override
  Future<Car> addCar({
    required String name,
    required int intervalDays,
    CarType type = Car.defaultType,
    CarColor color = Car.defaultColor,
  }) async {
    final cleanName = _validName(name);
    _validInterval(intervalDays);
    final ref = _cars.doc();
    await _guard(
      ref.set({
        'name': cleanName,
        'intervalDays': intervalDays,
        'type': type.name,
        'color': color.name,
        'lastStartedAt': null,
        'lastStartedBy': null,
        'lastStartId': null,
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
    return Car(
      id: ref.id,
      name: cleanName,
      intervalDays: intervalDays,
      type: type,
      color: color,
    );
  }

  @override
  Future<void> updateCar(
    String carId, {
    String? name,
    int? intervalDays,
    CarType? type,
    CarColor? color,
  }) async {
    if (intervalDays != null) _validInterval(intervalDays);
    await _requireCar(carId);
    await _guard(
      _cars.doc(carId).update({
        if (name != null) 'name': _validName(name),
        'intervalDays': ?intervalDays,
        'type': ?type?.name,
        'color': ?color?.name,
      }),
    );
  }

  @override
  Future<void> deleteCar(String carId) async {
    await _requireCar(carId);
    final starts = await _starts(carId).get();
    // The car's maintenance log and reminders live in household-level
    // collections.
    final services = await _db
        .collection('households/$householdId/services')
        .where('carId', isEqualTo: carId)
        .get();
    final plans = await _db
        .collection('households/$householdId/servicePlans')
        .where('carId', isEqualTo: carId)
        .get();
    final batch = _db.batch();
    for (final doc in [...starts.docs, ...services.docs, ...plans.docs]) {
      batch.delete(doc.reference);
    }
    batch.delete(_cars.doc(carId));
    await _guard(batch.commit());
  }

  @override
  Future<StartRecord> recordStart(
    String carId, {
    required DateTime at,
    required String by,
  }) async {
    final car = await _requireCar(carId);
    final startRef = _starts(carId).doc();
    final batch = _db.batch()
      ..set(startRef, {
        'startedAt': Timestamp.fromDate(at),
        'startedBy': by,
        'uid': uid,
        'recordedAt': FieldValue.serverTimestamp(),
      });

    final previous = car.lastStartedAt;
    if (previous == null || at.isAfter(previous)) {
      batch.update(_cars.doc(carId), {
        'lastStartedAt': Timestamp.fromDate(at),
        'lastStartedBy': by,
        'lastStartId': startRef.id,
      });
    }
    await _guard(batch.commit());
    return StartRecord(
      id: startRef.id,
      carId: carId,
      startedAt: at,
      startedBy: by,
    );
  }

  @override
  Future<void> deleteStart(String carId, String startId) async {
    await _requireCar(carId);
    final latest = await _starts(carId)
        .orderBy('startedAt', descending: true)
        .limit(2)
        .get();
    final remaining = latest.docs.where((d) => d.id != startId).firstOrNull;
    final next = remaining == null
        ? null
        : _startFrom(carId, remaining.id, remaining.data());

    final batch = _db.batch()
      ..delete(_starts(carId).doc(startId))
      ..update(_cars.doc(carId), {
        'lastStartedAt': next == null
            ? null
            : Timestamp.fromDate(next.startedAt),
        'lastStartedBy': next?.startedBy,
        'lastStartId': next?.id,
      });
    await _guard(batch.commit());
  }

  Future<Car> _requireCar(String carId) async {
    final snap = await _guard(_cars.doc(carId).get());
    final data = snap.data();
    if (data == null) throw NotFoundException('Car $carId does not exist');
    return _carFrom(snap.id, data);
  }

  static Car _carFrom(String id, Map<String, dynamic> data) => Car(
    id: id,
    name: data['name'] as String? ?? '',
    intervalDays:
        (data['intervalDays'] as num?)?.toInt() ?? Car.defaultIntervalDays,
    lastStartedAt: (data['lastStartedAt'] as Timestamp?)?.toDate(),
    lastStartedBy: data['lastStartedBy'] as String?,
    // Cars created before 1.3.0 have neither field.
    type: _byName(CarType.values, data['type'], Car.defaultType),
    color: _byName(CarColor.values, data['color'], Car.defaultColor),
  );

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.where((value) => value.name == name).firstOrNull ?? fallback;

  static StartRecord _startFrom(
    String carId,
    String id,
    Map<String, dynamic> data,
  ) => StartRecord(
    id: id,
    carId: carId,
    startedAt: (data['startedAt'] as Timestamp).toDate(),
    startedBy: data['startedBy'] as String? ?? '',
  );

  static String _validName(String name) {
    if (CarValidation.validateName(name) != null) {
      throw ValidationException('Invalid car name: "$name"');
    }
    return CarValidation.normalizeName(name);
  }

  static void _validInterval(int days) {
    if (!CarValidation.isValidInterval(days)) {
      throw ValidationException('Interval out of range: $days');
    }
  }

  static Future<T> _guard<T>(Future<T> operation) async {
    try {
      return await operation;
    } on FirebaseException catch (e) {
      throw StorageException(e.message ?? e.code, cause: e);
    }
  }
}
