import 'dart:async';

import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/features/cars/presentation/car_actions.dart';
import 'package:brisk/src/features/cars/presentation/cars_providers.dart';
import 'package:brisk/src/features/cars/presentation/widgets/car_card.dart';
import 'package:brisk/src/features/cars/presentation/widgets/summary_header.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final schedules = ref.watch(schedulesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: switch (schedules) {
        AsyncData(:final value) when value.isEmpty => const _EmptyState(),
        AsyncData(:final value) => _CarList(schedules: value),
        AsyncError() => const _ErrorState(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _CarList extends ConsumerWidget {
  const new({required this.schedules});

  final List<CarSchedule> schedules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: SummaryHeader(schedules: schedules)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          sliver: SliverList.separated(
            itemCount: schedules.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => CarCard(
              key: ValueKey(schedules[i].car.id),
              schedule: schedules[i],
              now: now,
              onStarted: () => _recordStart(context, ref, schedules[i].car),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _recordStart(
    BuildContext context,
    WidgetRef ref,
    Car car,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(carActionsProvider);
    unawaited(HapticFeedback.mediumImpact());

    try {
      final record = await actions.startNow(car.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.startRecorded(car.name)),
            action: SnackBarAction(
              label: l10n.actionUndo,
              onPressed: () => unawaited(actions.undoStart(record)),
            ),
          ),
        );
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
    }
  }
}

class _EmptyState extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.directions_car_outlined,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.homeEmptyTitle,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.homeEmptyBody,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(context.l10n.errorLoadingCars, textAlign: TextAlign.center),
      ),
    );
  }
}
