import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:meta/meta.dart';

/// A maintenance reminder of one car and kind: every [everyMonths] months
/// and/or every [everyKm] kilometers, counted from the last time it was done.
@immutable
final class ServicePlan {
  const new({
    required this.carId,
    required this.kind,
    this.everyMonths,
    this.everyKm,
  }) : assert(everyMonths != null || everyKm != null, 'Empty plan');

  static const int minMonths = 1;
  static const int maxMonths = 60;
  static const int minKm = 100;
  static const int maxKm = 100000;

  final String carId;
  final ServiceKind kind;
  final int? everyMonths;
  final int? everyKm;

  /// Document id: one plan per car and kind.
  String get id => idFor(carId, kind);

  static String idFor(String carId, ServiceKind kind) =>
      '${carId}_${kind.name}';

  static bool isValidMonths(int? months) =>
      months == null || (months >= minMonths && months <= maxMonths);

  static bool isValidKm(int? km) => km == null || (km >= minKm && km <= maxKm);

  @override
  bool operator ==(Object other) =>
      other is ServicePlan &&
      other.carId == carId &&
      other.kind == kind &&
      other.everyMonths == everyMonths &&
      other.everyKm == everyKm;

  @override
  int get hashCode => Object.hash(carId, kind, everyMonths, everyKm);

  @override
  String toString() =>
      'ServicePlan($carId, ${kind.name}, $everyMonths months, $everyKm km)';
}

enum PlanUrgency {
  /// Never logged: there is nothing to count from yet.
  noRecord,

  /// Only a distance plan and no odometer readings to compare.
  unknown,
  ok,

  /// Within two weeks or 500 km.
  soon,
  due,
}

/// Where a plan stands at a given moment.
@immutable
final class PlanStatus {
  /// [summary] is the car's log; [now] the current time.
  factory(ServicePlan plan, MaintenanceSummary summary, DateTime now) {
    final last = summary.latestByKind[plan.kind];
    if (last == null) {
      return PlanStatus._(plan, PlanUrgency.noRecord, null, null);
    }
    final months = plan.everyMonths;
    final dueDate = months == null
        ? null
        : addMonths(last.doneAt.startOfDay, months);
    final daysLeft = dueDate == null
        ? null
        : now.startOfDay.calendarDaysUntil(dueDate);

    final every = plan.everyKm;
    final doneAtKm = last.odometerKm;
    final currentKm = summary.odometerKm;
    final kmLeft = every == null || doneAtKm == null || currentKm == null
        ? null
        : doneAtKm + every - currentKm;

    final PlanUrgency urgency;
    if (daysLeft == null && kmLeft == null) {
      urgency = PlanUrgency.unknown;
    } else if ((daysLeft != null && daysLeft <= 0) ||
        (kmLeft != null && kmLeft <= 0)) {
      urgency = PlanUrgency.due;
    } else if ((daysLeft != null && daysLeft <= soonDays) ||
        (kmLeft != null && kmLeft <= soonKm)) {
      urgency = PlanUrgency.soon;
    } else {
      urgency = PlanUrgency.ok;
    }
    return PlanStatus._(plan, urgency, dueDate, kmLeft);
  }

  const new _(this.plan, this.urgency, this.dueDate, this.kmLeft);

  static const int soonDays = 14;
  static const int soonKm = 500;

  final ServicePlan plan;
  final PlanUrgency urgency;

  /// Day the plan is due by time; `null` without a months interval.
  final DateTime? dueDate;

  /// Kilometers until due (negative when past); `null` when unknown.
  final int? kmLeft;

  /// [date] plus [months] calendar months, clamped to the end of shorter
  /// months (Jan 31 + 1 month = Feb 28).
  static DateTime addMonths(DateTime date, int months) {
    final firstOfTarget = DateTime(date.year, date.month + months);
    final lastDay = DateTime(
      firstOfTarget.year,
      firstOfTarget.month + 1,
      0,
    ).day;
    return DateTime(
      firstOfTarget.year,
      firstOfTarget.month,
      date.day > lastDay ? lastDay : date.day,
    );
  }
}

/// A service that comes due by date, for the reminder planner.
typedef ServiceDue = ({String carId, ServiceKind kind, DateTime dueDate});

/// Date-based due days of every plan, given the household's whole log.
/// Plans by distance only, or never logged, have no date to remind on.
List<ServiceDue> serviceDues(
  Iterable<ServicePlan> plans,
  Iterable<ServiceRecord> services,
  DateTime now,
) {
  final byCar = <String, List<ServiceRecord>>{};
  for (final service in services) {
    (byCar[service.carId] ??= []).add(service);
  }
  return [
    for (final plan in plans)
      if (PlanStatus(
            plan,
            MaintenanceSummary(byCar[plan.carId] ?? const []),
            now,
          ).dueDate
          case final dueDate?)
        (carId: plan.carId, kind: plan.kind, dueDate: dueDate),
  ];
}
