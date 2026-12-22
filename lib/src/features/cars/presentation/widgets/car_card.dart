import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/features/cars/presentation/formatters.dart';
import 'package:brisk/src/features/cars/presentation/widgets/car_silhouette.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// A car in the home list: urgency badge, status, progress and primary action.
class CarCard extends StatelessWidget {
  const new({
    required this.schedule,
    required this.now,
    this.onStarted,
    this.onTap,
    this.showSilhouette = true,
    super.key,
  });

  final CarSchedule schedule;
  final DateTime now;
  final VoidCallback? onStarted;
  final VoidCallback? onTap;

  /// Whether to draw the car next to its name (the detail screen shows a
  /// larger one above instead).
  final bool showSilhouette;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final car = schedule.car;
    final color = context.urgencyColors.of(schedule.urgency);
    final last = car.lastStartedAt;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _UrgencyBadge(schedule: schedule, color: color),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          car.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          schedule.statusText(l10n),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showSilhouette) ...[
                    const SizedBox(width: 8),
                    ExcludeSemantics(
                      child: CarSilhouette(
                        type: car.type,
                        color: car.color,
                        width: 104,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: schedule.progress,
                  minHeight: 6,
                  color: color,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                switch ((last, car.lastStartedBy)) {
                  (null, _) => l10n.carNoStartsYet,
                  (final at?, final by?) when by.isNotEmpty =>
                    l10n.carLastStart(formatMoment(at, now, l10n), by),
                  (final at?, _) => l10n.carLastStartAnonymous(
                    formatMoment(at, now, l10n),
                  ),
                },
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                l10n.carEveryDays(car.intervalDays),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (onStarted != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: schedule.urgency.needsAction
                      ? FilledButton.icon(
                          onPressed: onStarted,
                          icon: const Icon(Icons.power_settings_new),
                          label: Text(l10n.actionStartedNow),
                        )
                      : FilledButton.tonalIcon(
                          onPressed: onStarted,
                          icon: const Icon(Icons.power_settings_new),
                          label: Text(l10n.actionStartedNow),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _UrgencyBadge extends StatelessWidget {
  const new({required this.schedule, required this.color});

  final CarSchedule schedule;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = schedule.daysLeft;
    final (value, unit) = switch (schedule.urgency) {
      CarUrgency.neverStarted => ('—', ''),
      CarUrgency.dueToday => ('0', l10n.badgeToday),
      CarUrgency.overdue => ('+${-days!}', l10n.badgeLate),
      CarUrgency.upcoming => ('$days', l10n.badgeDays(days!)),
    };

    return ExcludeSemantics(
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                height: 1,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            if (unit.isNotEmpty)
              Text(
                unit,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
