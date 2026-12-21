import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/sound_importer.dart';

/// Records every plan instead of touching Android notifications.
final class FakeReminderScheduler implements ReminderScheduler {
  final plans = <List<PlannedReminder>>[];

  List<PlannedReminder>? get last => plans.isEmpty ? null : plans.last;

  final settings = <ReminderSettings>[];
  int previews = 0;

  @override
  Future<void> apply(
    List<PlannedReminder> plan,
    ReminderSettings settings,
  ) async {
    plans.add(plan);
    this.settings.add(settings);
  }

  bool? lastPreviewAlarm;

  @override
  Future<void> preview(ReminderSettings settings, {bool alarm = false}) async {
    previews++;
    lastPreviewAlarm = alarm;
  }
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

/// Returns [result] (or throws [error]) instead of opening a file picker.
final class FakeSoundImporter implements SoundImporter {
  new({this.result, this.error});

  CustomSound? result;
  Exception? error;
  int imports = 0;
  SoundKind? lastKind;

  @override
  Future<CustomSound?> importSound(SoundKind kind) async {
    imports++;
    lastKind = kind;
    if (error case final error?) throw error;
    return result;
  }
}
