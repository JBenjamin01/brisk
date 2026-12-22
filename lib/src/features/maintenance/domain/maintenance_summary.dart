import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:meta/meta.dart';

/// What a car's maintenance log says at a glance.
@immutable
final class MaintenanceSummary {
  /// [services] are the entries of one car, in any order.
  factory(Iterable<ServiceRecord> services) {
    final newestFirst = services.toList()
      ..sort((a, b) => b.doneAt.compareTo(a.doneAt));
    final latest = <ServiceKind, ServiceRecord>{};
    int? odometer;
    for (final service in newestFirst) {
      latest.putIfAbsent(service.kind, () => service);
      final km = service.odometerKm;
      if (km != null && (odometer == null || km > odometer)) odometer = km;
    }
    return MaintenanceSummary._(latest, odometer);
  }

  const new _(this.latestByKind, this.odometerKm);

  /// The most recent entry of each kind that was ever logged, most recently
  /// done kind first.
  final Map<ServiceKind, ServiceRecord> latestByKind;

  /// Highest odometer reading logged for the car: readings only go up, so a
  /// back-dated entry cannot hide a newer one.
  final int? odometerKm;

  bool get isEmpty => latestByKind.isEmpty;

  /// Kinds that appear in the log, most recently done first.
  Iterable<ServiceKind> get kinds => latestByKind.keys;
}
