import 'package:meta/meta.dart';

/// How reminder notifications vibrate.
enum ReminderVibration {
  /// The phone's default vibration for notifications.
  system,
  short,
  long,
  insistent,
  off,
}

/// Per-device reminder preferences.
@immutable
final class ReminderSettings {
  const new({
    this.enabled = true,
    this.hour = 8,
    this.minute = 0,
    this.dayBefore = false,
    this.vibration = ReminderVibration.system,
  }) : assert(hour >= 0 && hour < 24, 'hour must be 0..23'),
       assert(minute >= 0 && minute < 60, 'minute must be 0..59');

  static const defaults = ReminderSettings();

  final bool enabled;

  /// Local time of day at which reminders fire.
  final int hour;
  final int minute;

  /// Also remind the day before a car is due.
  final bool dayBefore;

  final ReminderVibration vibration;

  /// [day] at the reminder time.
  DateTime on(DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    bool? dayBefore,
    ReminderVibration? vibration,
  }) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    dayBefore: dayBefore ?? this.dayBefore,
    vibration: vibration ?? this.vibration,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.hour == hour &&
      other.minute == minute &&
      other.dayBefore == dayBefore &&
      other.vibration == vibration;

  @override
  int get hashCode => Object.hash(enabled, hour, minute, dayBefore, vibration);
}
