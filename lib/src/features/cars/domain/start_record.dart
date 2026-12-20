import 'package:meta/meta.dart';

/// One recorded start of a car.
@immutable
final class StartRecord {
  const new({
    required this.id,
    required this.carId,
    required this.startedAt,
    required this.startedBy,
  });

  final String id;
  final String carId;
  final DateTime startedAt;

  /// Display name of the member who started the car.
  final String startedBy;

  @override
  bool operator ==(Object other) =>
      other is StartRecord &&
      other.id == id &&
      other.carId == carId &&
      other.startedAt == startedAt &&
      other.startedBy == startedBy;

  @override
  int get hashCode => Object.hash(id, carId, startedAt, startedBy);

  @override
  String toString() =>
      'StartRecord($id, car: $carId, at: $startedAt, by: $startedBy)';
}
