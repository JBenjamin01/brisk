import 'package:brisk/src/features/reminders/data/local_notification_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the default vibration keeps the original channel', () {
    expect(
      LocalNotificationScheduler.channelFor(ReminderSettings.defaults),
      'reminders',
    );
  });

  test('every vibration has its own channel', () {
    final channels = {
      for (final vibration in ReminderVibration.values)
        LocalNotificationScheduler.channelFor(
          ReminderSettings(vibration: vibration),
        ),
    };

    expect(channels, hasLength(ReminderVibration.values.length));
    expect(channels.every((id) => id.startsWith('reminders')), isTrue);
  });

  test('custom vibrations have a pattern, default and off do not', () {
    for (final vibration in ReminderVibration.values) {
      final pattern = LocalNotificationScheduler.vibrationPattern(vibration);
      final custom =
          vibration != ReminderVibration.system &&
          vibration != ReminderVibration.off;
      expect(pattern != null, custom, reason: vibration.name);
    }
    expect(
      LocalNotificationScheduler.vibrationPattern(ReminderVibration.insistent)!
          .length,
      greaterThan(
        LocalNotificationScheduler.vibrationPattern(ReminderVibration.short)!
            .length,
      ),
    );
  });
}
