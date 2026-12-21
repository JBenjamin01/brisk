import 'dart:io';

import 'package:brisk/src/features/reminders/data/local_notification_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const scheduler = LocalNotificationScheduler.channelFor;

  test("the phone's sound and vibration keep the original channel", () {
    expect(
      scheduler(const ReminderSettings(sound: ReminderSound.phone)),
      'reminders',
    );
  });

  test('every sound and vibration combination has its own channel', () {
    final channels = {
      for (final sound in ReminderSound.values)
        for (final vibration in ReminderVibration.values)
          scheduler(
            ReminderSettings(
              sound: sound,
              vibration: vibration,
              customSound: const CustomSound(uri: 'content://a', name: 'a'),
            ),
          ),
    };

    expect(
      channels,
      hasLength(ReminderSound.values.length * ReminderVibration.values.length),
    );
    expect(channels.every((id) => id.startsWith('reminders')), isTrue);
  });

  test('channel ids are stable', () {
    const settings = ReminderSettings(vibration: ReminderVibration.long);
    expect(scheduler(settings), scheduler(settings));
  });

  test('a different custom file gets a different channel', () {
    String channel(String uri) => scheduler(
      ReminderSettings(
        sound: ReminderSound.custom,
        customSound: CustomSound(uri: uri, name: 'x'),
      ),
    );

    expect(channel('content://a'), isNot(channel('content://b')));
  });

  test('a custom choice without a file falls back to the car key', () {
    expect(
      scheduler(const ReminderSettings(sound: ReminderSound.custom)),
      scheduler(ReminderSettings.defaults),
    );
  });

  test('every bundled sound has a raw resource', () {
    for (final sound in ReminderSound.values) {
      final bundled =
          sound != ReminderSound.phone && sound != ReminderSound.custom;
      expect(
        LocalNotificationScheduler.bundledSounds.containsKey(sound),
        bundled,
        reason: sound.name,
      );
    }
  });

  test('bundled sounds ship as raw resources kept from shrinking', () {
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    expect(keep, contains('@raw/brisk_*'));
    for (final name in [
      ...LocalNotificationScheduler.bundledSounds.values,
      ...LocalNotificationScheduler.bundledAlarms.values,
    ]) {
      expect(
        File('android/app/src/main/res/raw/$name.ogg').existsSync(),
        isTrue,
        reason: name,
      );
    }
  });

  test('custom vibrations have a pattern, default and off do not', () {
    for (final vibration in ReminderVibration.values) {
      final pattern = LocalNotificationScheduler.vibrationPattern(vibration);
      final custom =
          vibration != ReminderVibration.system &&
          vibration != ReminderVibration.off;
      expect(pattern != null, custom, reason: vibration.name);
    }
  });

  group('alarm mode', () {
    test('every alarm sound gets its own channel, apart from reminders', () {
      final alarms = {
        for (final sound in AlarmSound.values)
          scheduler(
            ReminderSettings(
              alarmMode: true,
              alarmSound: sound,
              customAlarm: const CustomSound(uri: 'content://a', name: 'a'),
            ),
            alarm: true,
          ),
      };

      expect(alarms, hasLength(AlarmSound.values.length));
      expect(alarms.every((id) => id.startsWith('reminders.alarm.')), isTrue);
      expect(alarms, isNot(contains(scheduler(ReminderSettings.defaults))));
    });

    test('keeps the alarm channel only while alarm mode is on', () {
      const off = ReminderSettings.defaults;
      final on = off.copyWith(alarmMode: true);

      expect(LocalNotificationScheduler.channelsFor(off), hasLength(1));
      expect(LocalNotificationScheduler.channelsFor(on), {
        scheduler(on),
        scheduler(on, alarm: true),
      });
    });

    test('every bundled alarm has a raw resource', () {
      for (final sound in AlarmSound.values) {
        final bundled = sound != AlarmSound.phone && sound != AlarmSound.custom;
        expect(
          LocalNotificationScheduler.bundledAlarms.containsKey(sound),
          bundled,
          reason: sound.name,
        );
      }
    });
  });
}
