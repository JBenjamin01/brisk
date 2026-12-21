import 'dart:typed_data';
import 'dart:ui';

import 'package:brisk/src/features/reminders/data/notification_actions.dart';
import 'package:brisk/src/features/reminders/data/notifications_platform.dart';
import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

/// [ReminderScheduler] backed by Android scheduled notifications.
///
/// Uses exact alarms when the user allowed them and inexact ones otherwise
/// (they may arrive a few minutes late).
///
/// Android fixes a channel's sound and vibration when the channel is created,
/// so each combination gets its own channel and the unused ones are deleted.
final class LocalNotificationScheduler implements ReminderScheduler {
  new(this._platform, {AppLocalizations Function()? strings})
    : _strings =
          strings ??
          (() => localizationsFor(PlatformDispatcher.instance.locale));

  /// Channel of the phone's own sound and vibration: the one Brisk used
  /// before sounds could be chosen, so tweaks made to it in the system
  /// settings survive.
  static const channelId = 'reminders';

  /// Id of the sample reminder shown by [preview]. Planned ids are hashes, a
  /// clash is practically impossible and would only replace the sample.
  static const previewId = 0x7ffffffe;

  final NotificationsPlatform _platform;
  final AppLocalizations Function() _strings;

  /// Notification channel for [settings].
  static String channelFor(ReminderSettings settings) {
    final sound = settings.effectiveSound;
    if (sound == ReminderSound.phone &&
        settings.vibration == ReminderVibration.system) {
      return channelId;
    }
    final soundKey = sound == ReminderSound.custom
        ? 'custom:${settings.customSound!.uri}'
        : sound.name;
    return '$channelId.${_hash('$soundKey|${settings.vibration.name}')}';
  }

  /// Raw resource of each bundled sound (`android/app/src/main/res/raw`).
  static const Map<ReminderSound, String> bundledSounds = {
    ReminderSound.carKey: 'brisk_car_key',
    ReminderSound.doorbell: 'brisk_doorbell',
    ReminderSound.chimes: 'brisk_chimes',
    ReminderSound.signal: 'brisk_signal',
    ReminderSound.bell: 'brisk_bell',
  };

  static AndroidNotificationSound? _sound(ReminderSettings settings) {
    final sound = settings.effectiveSound;
    return switch (sound) {
      ReminderSound.phone => null,
      ReminderSound.custom => UriAndroidNotificationSound(
        settings.customSound!.uri,
      ),
      _ => RawResourceAndroidNotificationSound(bundledSounds[sound]),
    };
  }

  /// 8 hex digits of FNV-1a: stable across runs, short enough for an id.
  static String _hash(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// Vibration in milliseconds: wait, vibrate, wait, vibrate...
  static Int64List? vibrationPattern(ReminderVibration vibration) =>
      switch (vibration) {
        ReminderVibration.system || ReminderVibration.off => null,
        ReminderVibration.short => Int64List.fromList([0, 250]),
        ReminderVibration.long => Int64List.fromList([0, 1200]),
        ReminderVibration.insistent => Int64List.fromList([
          0,
          600,
          300,
          600,
          300,
          600,
          300,
          600,
        ]),
      };

  @override
  Future<void> apply(
    List<PlannedReminder> plan,
    ReminderSettings settings,
  ) async {
    await _platform.ready();
    final plugin = _platform.plugin;
    final l10n = _strings();

    final wanted = {for (final reminder in plan) reminder.id};
    for (final pending in await plugin.pendingNotificationRequests()) {
      if (!wanted.contains(pending.id)) await plugin.cancel(id: pending.id);
    }

    final exact =
        await _platform.android?.canScheduleExactNotifications() ?? false;
    final pending = _details(l10n, settings, snooze: true);
    // A heads-up for tomorrow has nothing to snooze: the car is not due yet.
    final upcoming = _details(l10n, settings);

    for (final reminder in plan) {
      final (title, body) = switch (reminder.kind) {
        ReminderKind.upcoming => (
          l10n.reminderUpcomingTitle(reminder.carName),
          l10n.reminderUpcomingBody,
        ),
        ReminderKind.due => (
          l10n.reminderDueTitle(reminder.carName),
          l10n.reminderDueBody,
        ),
        ReminderKind.overdue => (
          l10n.reminderOverdueTitle(reminder.carName),
          l10n.reminderOverdueBody(reminder.daysOverdue),
        ),
      };
      await plugin.zonedSchedule(
        id: reminder.id,
        scheduledDate: tz.TZDateTime.from(reminder.fireAt, tz.local),
        notificationDetails: reminder.kind == ReminderKind.upcoming
            ? upcoming
            : pending,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: reminder.carId,
      );
    }
    await _deleteOtherChannels(keep: channelFor(settings));
  }

  @override
  Future<void> preview(ReminderSettings settings) async {
    await _platform.ready();
    final l10n = _strings();
    await _platform.plugin.show(
      id: previewId,
      title: l10n.reminderPreviewTitle,
      body: l10n.reminderPreviewBody,
      notificationDetails: _details(l10n, settings, buttons: false),
    );
    await _deleteOtherChannels(keep: channelFor(settings));
  }

  NotificationDetails _details(
    AppLocalizations l10n,
    ReminderSettings settings, {
    bool buttons = true,
    bool snooze = false,
  }) => NotificationDetails(
    android: AndroidNotificationDetails(
      channelFor(settings),
      l10n.reminderChannelName,
      channelDescription: l10n.reminderChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      icon: 'ic_stat_brisk',
      // Brand orange (BriskTheme.seed) tints the small icon and header.
      color: const Color(0xFFE4572E),
      sound: _sound(settings),
      enableVibration: settings.vibration != ReminderVibration.off,
      vibrationPattern: vibrationPattern(settings.vibration),
      actions: [
        if (buttons)
          AndroidNotificationAction(
            NotificationActions.started,
            l10n.actionStartedNow,
          ),
        if (buttons && snooze)
          AndroidNotificationAction(
            NotificationActions.snooze,
            l10n.reminderActionSnooze,
          ),
      ],
    ),
  );

  /// Removes reminder channels of earlier choices, so the system settings
  /// only list the one in use.
  Future<void> _deleteOtherChannels({required String keep}) async {
    final android = _platform.android;
    if (android == null) return;
    final channels = await android.getNotificationChannels() ?? const [];
    for (final channel in channels) {
      final ours =
          channel.id == channelId || channel.id.startsWith('$channelId.');
      if (ours && channel.id != keep) {
        await android.deleteNotificationChannel(channelId: channel.id);
      }
    }
  }
}

/// [NotificationPermissions] for Android, remembering whether we asked.
final class AndroidNotificationPermissions implements NotificationPermissions {
  new(this._platform, [SharedPreferencesAsync? preferences])
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const _askedKey = 'reminders.permissionAsked';

  final NotificationsPlatform _platform;
  final SharedPreferencesAsync _prefs;

  @override
  Future<bool> shouldAsk() async {
    if (await _prefs.getBool(_askedKey) ?? false) return false;
    await _platform.ready();
    final enabled = await _platform.android?.areNotificationsEnabled();
    return enabled == false;
  }

  @override
  Future<void> request() async {
    await _prefs.setBool(_askedKey, true);
    await _platform.ready();
    await _platform.android?.requestNotificationsPermission();
  }

  @override
  Future<void> dismiss() => _prefs.setBool(_askedKey, true);

  @override
  Future<NotificationAccess> access() async {
    await _platform.ready();
    final android = _platform.android;
    return (
      notifications: await android?.areNotificationsEnabled() ?? false,
      exactAlarms: await android?.canScheduleExactNotifications() ?? false,
    );
  }

  @override
  Future<void> requestExactAlarms() async {
    await _platform.ready();
    await _platform.android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> openNotificationSettings() async {
    await _platform.ready();
    await _platform.android?.openAppNotificationSettings();
  }
}
