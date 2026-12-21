import 'dart:async';

import 'package:brisk/src/features/reminders/data/notification_actions.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Lazily initialized access to the notifications plugin and time zones.
final class NotificationsPlatform {
  new([FlutterLocalNotificationsPlugin? plugin])
    : plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin plugin;
  Future<void>? _ready;

  /// Initializes the plugin and the local time zone once.
  Future<void> ready() => _ready ??= _initialize();

  AndroidFlutterLocalNotificationsPlugin? get android => plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> _initialize() async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object {
      // Unknown zone: keep UTC. Scheduling uses absolute instants, so
      // reminders still fire at the right moment.
    }
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_brisk'),
      ),
      // Buttons run in the background; the app may be open or closed.
      onDidReceiveNotificationResponse: (response) =>
          unawaited(onNotificationAction(response)),
      onDidReceiveBackgroundNotificationResponse: onNotificationAction,
    );
  }
}
