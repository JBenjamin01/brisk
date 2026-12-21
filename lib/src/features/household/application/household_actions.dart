import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/household_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Joining and creating households, keeping the device session in step.
final class HouseholdActions {
  const new(this._repository, this._session);

  final HouseholdRepository _repository;
  final SessionController _session;

  /// Creates a household and enters it as [memberName].
  Future<Household> create({
    required String name,
    required String memberName,
  }) async {
    final household = await _repository.create(
      name: name,
      memberName: memberName,
    );
    await _session.enter(householdId: household.id, displayName: memberName);
    return household;
  }

  /// Joins the household using [code] and enters it as [memberName].
  ///
  /// Throws `NotFoundException` when the code is unknown.
  Future<Household> join({
    required String code,
    required String memberName,
  }) async {
    final household = await _repository.join(
      code: code,
      memberName: memberName,
    );
    await _session.enter(householdId: household.id, displayName: memberName);
    return household;
  }
}

final householdActionsProvider = Provider<HouseholdActions>(
  (ref) => HouseholdActions(
    ref.watch(householdRepositoryProvider),
    ref.read(sessionProvider.notifier),
  ),
);
