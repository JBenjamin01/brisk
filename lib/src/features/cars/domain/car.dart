import 'package:meta/meta.dart';

/// A vehicle that has to be started regularly.
@immutable
final class Car {
  const new({
    required this.id,
    required this.name,
    required this.intervalDays,
    this.lastStartedAt,
    this.lastStartedBy,
  });

  static const minIntervalDays = 1;
  static const maxIntervalDays = 60;
  static const defaultIntervalDays = 3;
  static const maxNameLength = 40;

  final String id;
  final String name;

  /// How many calendar days may pass between two starts.
  final int intervalDays;

  /// When the car was last started, or `null` if it never was.
  final DateTime? lastStartedAt;

  /// Display name of the member who last started it.
  final String? lastStartedBy;

  bool get hasBeenStarted => lastStartedAt != null;

  Car copyWith({
    String? name,
    int? intervalDays,
    DateTime? Function()? lastStartedAt,
    String? Function()? lastStartedBy,
  }) {
    return Car(
      id: id,
      name: name ?? this.name,
      intervalDays: intervalDays ?? this.intervalDays,
      lastStartedAt: lastStartedAt != null
          ? lastStartedAt()
          : this.lastStartedAt,
      lastStartedBy: lastStartedBy != null
          ? lastStartedBy()
          : this.lastStartedBy,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Car &&
      other.id == id &&
      other.name == name &&
      other.intervalDays == intervalDays &&
      other.lastStartedAt == lastStartedAt &&
      other.lastStartedBy == lastStartedBy;

  @override
  int get hashCode =>
      Object.hash(id, name, intervalDays, lastStartedAt, lastStartedBy);

  @override
  String toString() =>
      'Car($id, $name, every $intervalDays d, last: $lastStartedAt by $lastStartedBy)';
}
