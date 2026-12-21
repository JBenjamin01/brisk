import 'package:brisk/src/features/household/domain/household.dart';

/// Households and their membership.
///
/// All methods act on behalf of the signed-in user of this device.
abstract interface class HouseholdRepository {
  /// Creates a household with a fresh join code and adds the user as its
  /// first member.
  Future<Household> create({required String name, required String memberName});

  /// Joins the household that currently uses [code].
  ///
  /// Throws `NotFoundException` when no household uses that code.
  Future<Household> join({required String code, required String memberName});

  /// Emits the household, or `null` once the user is no longer a member.
  Stream<Household?> watch(String householdId);

  Stream<List<Member>> watchMembers(String householdId);

  /// Replaces the join code; previous invitations stop working.
  Future<String> rotateCode(String householdId);

  Future<void> updateDisplayName(String householdId, String displayName);

  /// Removes the user from the household. Other members keep its data.
  Future<void> leave(String householdId);
}
