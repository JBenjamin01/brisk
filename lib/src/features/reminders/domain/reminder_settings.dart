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

/// Sound of reminder notifications.
enum ReminderSound {
  /// The double chirp of a car's remote: Brisk's own sound.
  carKey,
  doorbell,
  chimes,
  signal,
  bell,

  /// The phone's default notification sound.
  phone,

  /// An audio file the person picked ([ReminderSettings.customSound]).
  custom,
}

/// An audio file imported into the phone's notification sounds.
@immutable
final class CustomSound {
  const new({required this.uri, required this.name});

  /// `content://` address the system can play.
  final String uri;

  /// Name shown in the app (the file name without extension).
  final String name;

  @override
  bool operator ==(Object other) =>
      other is CustomSound && other.uri == uri && other.name == name;

  @override
  int get hashCode => Object.hash(uri, name);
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
    this.sound = ReminderSound.carKey,
    this.customSound,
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

  final ReminderSound sound;

  /// Last imported file; kept when another sound is picked so it can be
  /// chosen again.
  final CustomSound? customSound;

  /// The sound that actually plays: a custom choice without a file falls back
  /// to Brisk's own sound.
  ReminderSound get effectiveSound =>
      sound == ReminderSound.custom && customSound == null
      ? ReminderSound.carKey
      : sound;

  /// [day] at the reminder time.
  DateTime on(DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    bool? dayBefore,
    ReminderVibration? vibration,
    ReminderSound? sound,
    CustomSound? customSound,
  }) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    dayBefore: dayBefore ?? this.dayBefore,
    vibration: vibration ?? this.vibration,
    sound: sound ?? this.sound,
    customSound: customSound ?? this.customSound,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.hour == hour &&
      other.minute == minute &&
      other.dayBefore == dayBefore &&
      other.vibration == vibration &&
      other.sound == sound &&
      other.customSound == customSound;

  @override
  int get hashCode => Object.hash(
    enabled,
    hour,
    minute,
    dayBefore,
    vibration,
    sound,
    customSound,
  );
}
