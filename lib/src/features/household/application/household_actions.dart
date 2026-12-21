import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/household_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Household operations, keeping the device session in step.
final class HouseholdActions {
  const new(this._repository, this._session, this._householdId);

  final HouseholdRepository _repository;
  final SessionController _session;
  final String? Function() _householdId;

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

  /// Replaces the invitation code of the current household.
  Future<String> rotateCode() => _repository.rotateCode(_current());

  /// Changes how the other members see this device.
  Future<void> rename(String displayName) async {
    final name =
        Member.cleanName(displayName) ??
        (throw ValidationException('Invalid display name: "$displayName"'));
    await _repository.updateDisplayName(_current(), name);
    await _session.rename(name);
  }

  /// Leaves the current household and returns to onboarding.
  Future<void> leave() async {
    await _repository.leave(_current());
    await _session.clear();
  }

  String _current() =>
      _householdId() ?? (throw StateError('Not inside a household'));
}

final householdActionsProvider = Provider<HouseholdActions>(
  (ref) => HouseholdActions(
    ref.watch(householdRepositoryProvider),
    ref.read(sessionProvider.notifier),
    () => ref.read(currentHouseholdIdProvider),
  ),
);
