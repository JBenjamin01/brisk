import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/reminders/domain/reminder_planner.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/snooze_store.dart';

/// Plans reminders for the current state and applies them to the device.
final class ReminderSync {
  const new({
    required this._scheduler,
    required this._clock,
    required this._snoozes,
    this._planner = const ReminderPlanner(),
  });

  final ReminderScheduler _scheduler;
  final Clock _clock;
  final SnoozeStore _snoozes;
  final ReminderPlanner _planner;

  Future<void> sync(Iterable<Car> cars, ReminderSettings settings) async {
    final now = _clock.now();
    await _scheduler.apply(
      _planner.plan(
        cars,
        now: now,
        settings: settings,
        snoozes: await _snoozes.load(now),
      ),
      settings,
    );
  }

  /// Cancels every pending reminder (e.g. after leaving the household).
  Future<void> clear() => _scheduler.apply(const [], ReminderSettings.defaults);
}
