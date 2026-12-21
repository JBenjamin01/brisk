import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';

/// Records every plan instead of touching Android notifications.
final class FakeReminderScheduler implements ReminderScheduler {
  final plans = <List<PlannedReminder>>[];

  List<PlannedReminder>? get last => plans.isEmpty ? null : plans.last;

  @override
  Future<void> apply(List<PlannedReminder> plan) async => plans.add(plan);
}

final class FakeNotificationPermissions implements NotificationPermissions {
  new({this.ask = false});

  bool ask;
  int requested = 0;
  int dismissed = 0;

  @override
  Future<bool> shouldAsk() async => ask;

  @override
  Future<void> request() async {
    requested++;
    ask = false;
  }

  @override
  Future<void> dismiss() async {
    dismissed++;
    ask = false;
  }

  NotificationAccess current = (notifications: true, exactAlarms: false);
  int exactRequests = 0;
  int settingsOpened = 0;

  @override
  Future<NotificationAccess> access() async => current;

  @override
  Future<void> requestExactAlarms() async => exactRequests++;

  @override
  Future<void> openNotificationSettings() async => settingsOpened++;
}
