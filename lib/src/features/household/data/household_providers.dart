import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/household/data/firestore_household_repository.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/household/domain/household_repository.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SharedPreferencesSessionStore(),
);

/// Households, acting as the signed-in user.
///
/// Only read after [currentUidProvider] has resolved (see `appStartupProvider`).
final householdRepositoryProvider = Provider<HouseholdRepository>(
  (ref) => FirestoreHouseholdRepository(
    ref.watch(firestoreProvider),
    uid: ref.watch(currentUidProvider).requireValue,
  ),
);
