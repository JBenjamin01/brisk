import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The device session: which household it belongs to and under what name.
final class SessionController extends AsyncNotifier<Session> {
  @override
  Future<Session> build() => ref.watch(sessionStoreProvider).load();

  /// Remembers that this device is now [displayName] in [householdId].
  Future<void> enter({
    required String householdId,
    required String displayName,
  }) => _save(Session(householdId: householdId, displayName: displayName));

  Future<void> rename(String displayName) => _save(
    Session(householdId: state.value?.householdId, displayName: displayName),
  );

  /// Forgets the household, sending the user back to onboarding.
  Future<void> clear() async {
    await ref.read(sessionStoreProvider).clear();
    state = const AsyncData(Session.empty);
  }

  Future<void> _save(Session session) async {
    await ref.read(sessionStoreProvider).save(session);
    state = AsyncData(session);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, Session>(
  SessionController.new,
);

/// Id of the household this device belongs to, if any.
final currentHouseholdIdProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.value?.householdId)),
);

/// Everything that must be ready before the first screen: the anonymous
/// identity and the stored session.
///
/// Retry a failed startup by invalidating [currentUidProvider].
final appStartupProvider = FutureProvider<void>((ref) async {
  await ref.watch(currentUidProvider.future);
  await ref.read(sessionProvider.future);
}, retry: noRetry);
