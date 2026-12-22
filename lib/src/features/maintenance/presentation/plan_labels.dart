import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// "Every 6 months or 5,000 km".
String planIntervalText(AppLocalizations l10n, ServicePlan plan) {
  final months = plan.everyMonths;
  final km = plan.everyKm;
  final parts = [
    if (months != null) l10n.planMonths(months),
    if (km != null) formatKm(km, l10n),
  ];
  return l10n.planEvery(
    parts.length == 2 ? l10n.planOr(parts[0], parts[1]) : parts.single,
  );
}

/// "Due now", "In 20 days", "In 800 km" or "In 20 days or 800 km".
String planStatusText(AppLocalizations l10n, PlanStatus status, DateTime now) {
  switch (status.urgency) {
    case PlanUrgency.noRecord:
      return l10n.planNoRecord;
    case PlanUrgency.unknown:
      return l10n.planUnknown;
    case PlanUrgency.due:
      return l10n.planDue;
    case PlanUrgency.ok || PlanUrgency.soon:
      final due = status.dueDate;
      final days = due == null ? null : _daysUntil(now, due);
      final km = status.kmLeft;
      return switch ((days, km)) {
        (final days?, final km?) => l10n.planDueInDaysOrKm(
          days,
          formatKm(km, l10n),
        ),
        (final days?, null) => l10n.planDueInDays(days),
        (null, final km?) => l10n.planDueInKm(formatKm(km, l10n)),
        // ok/soon always has one of the two.
        (null, null) => l10n.planUnknown,
      };
  }
}

int _daysUntil(DateTime now, DateTime day) => DateTime.utc(
  day.year,
  day.month,
  day.day,
).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

/// Small colored label with [text] for [urgency].
class PlanBadge extends StatelessWidget {
  const new({required this.urgency, required this.text, super.key});

  final PlanUrgency urgency;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (urgency) {
      PlanUrgency.due => (scheme.errorContainer, scheme.onErrorContainer),
      PlanUrgency.soon => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      _ => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
