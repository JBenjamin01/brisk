import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The household of this device, or `null` when it is not (or no longer) a
/// member of one.
final currentHouseholdProvider = StreamProvider<Household?>((ref) {
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId == null) return Stream.value(null);
  return ref.watch(householdRepositoryProvider).watch(householdId);
});

/// Members of the current household, oldest first.
final householdMembersProvider = StreamProvider<List<Member>>((ref) {
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId == null) return Stream.value(const []);
  return ref.watch(householdRepositoryProvider).watchMembers(householdId);
});
