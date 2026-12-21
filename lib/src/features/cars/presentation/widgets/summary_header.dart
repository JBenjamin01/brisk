import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// One-line answer to "does anything need to be started?".
class SummaryHeader extends StatelessWidget {
  const new({required this.schedules, super.key});

  final List<CarSchedule> schedules;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pending = schedules.where((s) => s.urgency.needsAction).toList();
    final allGood = pending.isEmpty;
    final color = allGood
        ? context.urgencyColors.upcoming
        : context.urgencyColors.of(pending.first.urgency);

    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              allGood
                  ? l10n.homeSummaryAllGood
                  : l10n.homeSummaryPending(pending.length),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            if (!allGood) ...[
              const SizedBox(height: 4),
              Text(
                pending.map((s) => s.car.name).join(' · '),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
