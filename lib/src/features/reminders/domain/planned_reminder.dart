import 'package:meta/meta.dart';

enum ReminderKind {
  /// The car is due the next day (optional heads-up).
  upcoming,

  /// The car is due that day (or was never started).
  due,

  /// The due day has passed and nobody has started it yet.
  overdue,
}

/// A notification the device should show at [fireAt].
@immutable
final class PlannedReminder {
  const new({
    required this.id,
    required this.carId,
    required this.carName,
    required this.fireAt,
    required this.kind,
    this.daysOverdue = 0,
  });

  /// Stable notification id: the same car and day always map to the same id,
  /// so re-applying a plan replaces notifications instead of duplicating them.
  final int id;
  final String carId;
  final String carName;
  final DateTime fireAt;
  final ReminderKind kind;

  /// Whole days past the due day at [fireAt]; 0 for [ReminderKind.due].
  final int daysOverdue;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.carId == carId &&
      other.carName == carName &&
      other.fireAt == fireAt &&
      other.kind == kind &&
      other.daysOverdue == daysOverdue;

  @override
  int get hashCode =>
      Object.hash(id, carId, carName, fireAt, kind, daysOverdue);

  @override
  String toString() => 'PlannedReminder($carName, ${kind.name}, $fireAt)';
}
