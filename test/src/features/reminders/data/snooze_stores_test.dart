import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  final now = DateTime.now();

  test('is empty when nothing is stored', () async {
    expect(await SharedPreferencesSnoozeStore().load(now), isEmpty);
  });

  test('keeps one snooze per car, the latest one', () async {
    final store = SharedPreferencesSnoozeStore();
    final inAnHour = now.add(const Duration(hours: 1));
    final inTwoHours = now.add(const Duration(hours: 2));
    await store.snooze('c1', inAnHour);
    await store.snooze('c2', inAnHour);
    await store.snooze('c1', inTwoHours);

    final loaded = await SharedPreferencesSnoozeStore().load(now);
    expect(loaded.keys, unorderedEquals(['c1', 'c2']));
    expect(
      loaded['c1']!.millisecondsSinceEpoch,
      inTwoHours.millisecondsSinceEpoch,
    );
  });

  test('forgets snoozes that already fired', () async {
    await SharedPreferencesSnoozeStore().snooze(
      'c1',
      now.add(const Duration(hours: 1)),
    );

    final later = now.add(const Duration(hours: 2));
    expect(await SharedPreferencesSnoozeStore().load(later), isEmpty);
  });

  test('ignores corrupt data', () async {
    await SharedPreferencesAsync().setString('reminders.snoozes', '{nope');

    expect(await SharedPreferencesSnoozeStore().load(now), isEmpty);
  });
}
