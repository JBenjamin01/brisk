import 'package:meta/meta.dart';

/// Kinds of maintenance a household can log for a car.
enum ServiceKind {
  fuel,
  oil,
  brakeFluid,
  coolant,
  tires,
  battery,
  wash,
  inspection,

  /// Anything else; the note says what it was.
  other,
}

/// One maintenance entry of a car: what was done, when and, optionally, at
/// which odometer reading, for how much and with which note.
@immutable
final class ServiceRecord {
  const new({
    required this.id,
    required this.carId,
    required this.kind,
    required this.doneAt,
    required this.by,
    this.odometerKm,
    this.cost,
    this.note,
  });

  static const int maxOdometerKm = 2000000;
  static const double maxCost = 10000000;
  static const int maxNoteLength = 200;

  final String id;
  final String carId;
  final ServiceKind kind;
  final DateTime doneAt;

  /// Display name of the member who logged it.
  final String by;
  final int? odometerKm;
  final double? cost;
  final String? note;

  @override
  bool operator ==(Object other) =>
      other is ServiceRecord &&
      other.id == id &&
      other.carId == carId &&
      other.kind == kind &&
      other.doneAt == doneAt &&
      other.by == by &&
      other.odometerKm == odometerKm &&
      other.cost == cost &&
      other.note == note;

  @override
  int get hashCode =>
      Object.hash(id, carId, kind, doneAt, by, odometerKm, cost, note);

  @override
  String toString() => 'ServiceRecord($id, car: $carId, ${kind.name}, $doneAt)';
}

/// Values of a new entry, before it has an id.
typedef ServiceDraft = ({
  ServiceKind kind,
  DateTime doneAt,
  int? odometerKm,
  double? cost,
  String? note,
});

/// Rules shared by the form and the repositories.
abstract final class ServiceValidation {
  /// Trims the note and turns an empty one into `null`.
  static String? cleanNote(String? note) {
    final trimmed = note?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static bool isValidOdometer(int? km) =>
      km == null || (km >= 0 && km <= ServiceRecord.maxOdometerKm);

  static bool isValidCost(double? cost) =>
      cost == null || (cost >= 0 && cost <= ServiceRecord.maxCost);

  static bool isValidNote(String? note) =>
      note == null || note.length <= ServiceRecord.maxNoteLength;

  /// Parses "12.5", "12,5" or "1200"; `null` for anything else.
  static double? parseCost(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
    return double.parse(normalized);
  }
}
