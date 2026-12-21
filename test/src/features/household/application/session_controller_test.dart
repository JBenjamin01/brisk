import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemorySessionStore store;
  late ProviderContainer container;

  setUp(() {
    store = InMemorySessionStore(
      const Session(householdId: 'house-1', displayName: 'Ana'),
    );
    container = ProviderContainer(
      overrides: [sessionStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
  });

  SessionController controller() => container.read(sessionProvider.notifier);

  test('loads the stored session', () async {
    final session = await container.read(sessionProvider.future);

    expect(session.householdId, 'house-1');
    expect(container.read(currentHouseholdIdProvider), 'house-1');
  });

  test('enter persists and exposes the new session', () async {
    await container.read(sessionProvider.future);

    await controller().enter(householdId: 'house-2', displayName: 'Luis');

    expect(container.read(currentHouseholdIdProvider), 'house-2');
    expect((await store.load()).displayName, 'Luis');
  });

  test('rename keeps the household', () async {
    await container.read(sessionProvider.future);

    await controller().rename('Ana María');

    expect(
      await store.load(),
      const Session(householdId: 'house-1', displayName: 'Ana María'),
    );
  });

  test('clear forgets the household', () async {
    await container.read(sessionProvider.future);

    await controller().clear();

    expect(container.read(sessionProvider).value, Session.empty);
    expect((await store.load()).isInHousehold, isFalse);
  });
}
