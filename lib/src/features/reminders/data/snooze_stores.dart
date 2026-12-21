import 'dart:convert';

import 'package:brisk/src/features/reminders/domain/snooze_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [SnoozeStore] backed by Android shared preferences, so snoozes made from a
/// notification (in a background isolate) are seen by the app and vice versa.
final class SharedPreferencesSnoozeStore implements SnoozeStore {
  new([SharedPreferencesAsync? preferences])
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const _key = 'reminders.snoozes';

  final SharedPreferencesAsync _prefs;

  @override
  Future<Map<String, DateTime>> load(DateTime now) async =>
      _pending(await _read(), now);

  @override
  Future<void> snooze(String carId, DateTime until) async {
    final snoozes = _pending(await _read(), DateTime.now())..[carId] = until;
    await _prefs.setString(
      _key,
      jsonEncode({
        for (final MapEntry(:key, :value) in snoozes.entries)
          key: value.millisecondsSinceEpoch,
      }),
    );
  }

  Future<Map<String, DateTime>> _read() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final MapEntry(:key, :value) in decoded.entries)
          if (value is int) key: DateTime.fromMillisecondsSinceEpoch(value),
      };
    } on FormatException {
      return {};
    }
  }

  static Map<String, DateTime> _pending(
    Map<String, DateTime> snoozes,
    DateTime now,
  ) => {
    for (final MapEntry(:key, :value) in snoozes.entries)
      if (value.isAfter(now)) key: value,
  };
}

/// [SnoozeStore] kept in memory. Used in tests.
final class InMemorySnoozeStore implements SnoozeStore {
  new([Map<String, DateTime>? snoozes]) : snoozes = snoozes ?? {};

  final Map<String, DateTime> snoozes;

  @override
  Future<Map<String, DateTime>> load(DateTime now) async => {
    for (final MapEntry(:key, :value) in snoozes.entries)
      if (value.isAfter(now)) key: value,
  };

  @override
  Future<void> snooze(String carId, DateTime until) async =>
      snoozes[carId] = until;
}
