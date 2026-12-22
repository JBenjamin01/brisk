import 'package:brisk/src/features/cars/domain/car_look.dart';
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
    this.type = defaultType,
    this.color = defaultColor,
  });

  static const CarType defaultType = CarType.sedan;
  static const CarColor defaultColor = CarColor.silver;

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

  /// Kind of vehicle, for its silhouette.
  final CarType type;

  /// Paint color of the silhouette.
  final CarColor color;

  bool get hasBeenStarted => lastStartedAt != null;

  Car copyWith({
    String? name,
    int? intervalDays,
    DateTime? Function()? lastStartedAt,
    String? Function()? lastStartedBy,
    CarType? type,
    CarColor? color,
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
      type: type ?? this.type,
      color: color ?? this.color,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Car &&
      other.id == id &&
      other.name == name &&
      other.intervalDays == intervalDays &&
      other.lastStartedAt == lastStartedAt &&
      other.lastStartedBy == lastStartedBy &&
      other.type == type &&
      other.color == color;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    intervalDays,
    lastStartedAt,
    lastStartedBy,
    type,
    color,
  );

  @override
  String toString() =>
      'Car($id, $name, ${type.name}/${color.name}, every $intervalDays d, '
      'last: $lastStartedAt by $lastStartedBy)';
}
