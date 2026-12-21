import 'dart:ui';

import 'package:brisk/src/features/reminders/data/notification_actions.dart';
import 'package:brisk/src/features/reminders/data/notifications_platform.dart';
import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

/// [ReminderScheduler] backed by Android scheduled notifications.
///
/// Uses exact alarms when the user allowed them and inexact ones otherwise
/// (they may arrive a few minutes late).
final class LocalNotificationScheduler implements ReminderScheduler {
  new(this._platform, {AppLocalizations Function()? strings})
    : _strings =
          strings ??
          (() => localizationsFor(PlatformDispatcher.instance.locale));

  static const channelId = 'reminders';

  final NotificationsPlatform _platform;
  final AppLocalizations Function() _strings;

  @override
  Future<void> apply(List<PlannedReminder> plan) async {
    await _platform.ready();
    final plugin = _platform.plugin;
    final l10n = _strings();

    final wanted = {for (final reminder in plan) reminder.id};
    for (final pending in await plugin.pendingNotificationRequests()) {
      if (!wanted.contains(pending.id)) await plugin.cancel(id: pending.id);
    }

    final exact =
        await _platform.android?.canScheduleExactNotifications() ?? false;
    NotificationDetails details({required bool snooze}) => NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.reminderChannelName,
        channelDescription: l10n.reminderChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        icon: 'ic_stat_brisk',
        // Brand orange (BriskTheme.seed) tints the small icon and header.
        color: const Color(0xFFE4572E),
        actions: [
          AndroidNotificationAction(
            NotificationActions.started,
            l10n.actionStartedNow,
          ),
          if (snooze)
            AndroidNotificationAction(
              NotificationActions.snooze,
              l10n.reminderActionSnooze,
            ),
        ],
      ),
    );
    final pending = details(snooze: true);
    // A heads-up for tomorrow has nothing to snooze: the car is not due yet.
    final upcoming = details(snooze: false);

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
