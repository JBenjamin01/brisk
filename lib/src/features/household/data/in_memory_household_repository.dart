import 'dart:async';

import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/core/ids.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/household_repository.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';

/// [HouseholdRepository] kept in memory, acting as user [uid].
///
/// Several instances can share one [InMemoryHouseholdBackend] to simulate
/// different devices.
final class InMemoryHouseholdRepository implements HouseholdRepository {
  new({
    required this.uid,
    InMemoryHouseholdBackend? backend,
    IdGenerator? ids,
    this._clock = const SystemClock(),
  }) : _backend = backend ?? InMemoryHouseholdBackend(),
       _ids = ids ?? RandomIdGenerator();

  final String uid;
  final InMemoryHouseholdBackend _backend;
  final IdGenerator _ids;
  final Clock _clock;

  @override
  Future<Household> create({
    required String name,
    required String memberName,
  }) async {
    final household = Household(
      id: _ids.next(),
      name: name.trim(),
      joinCode: _backend._uniqueCode(),
    );
    _backend
      .._households[household.id] = household
      .._members[household.id] = {uid: _member(memberName)}
      .._notify();
    return household;
  }

  @override
  Future<Household> join({
    required String code,
    required String memberName,
  }) async {
    final normalized = JoinCode.normalize(code);
    final household = _backend._households.values
        .where((h) => h.joinCode == normalized)
        .firstOrNull;
    if (household == null) {
      throw NotFoundException('No household uses code $normalized');
    }
    _backend
      .._members[household.id]![uid] = _member(memberName)
      .._notify();
    return household;
  }

  @override
  Stream<Household?> watch(String householdId) => _backend._watch(
    () => _isMember(householdId) ? _backend._households[householdId] : null,
  );

  @override
  Stream<List<Member>> watchMembers(String householdId) => _backend._watch(
    () => _isMember(householdId)
        ? (_backend._members[householdId]!.values.toList()
            ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt)))
        : const <Member>[],
  );

  @override
  Future<String> rotateCode(String householdId) async {
    _requireMember(householdId);
    final code = _backend._uniqueCode();
    _backend
      .._households[householdId] = _backend._households[householdId]!.copyWith(
        joinCode: code,
      )
      .._notify();
    return code;
  }

  @override
  Future<void> updateDisplayName(String householdId, String displayName) async {
    _requireMember(householdId);
    final members = _backend._members[householdId]!;
    final current = members[uid]!;
    members[uid] = Member(
      uid: uid,
      displayName: _cleanName(displayName),
      joinedAt: current.joinedAt,
    );
    _backend._notify();
  }

  @override
  Future<void> leave(String householdId) async {
    _requireMember(householdId);
    _backend
      .._members[householdId]!.remove(uid)
      .._notify();
  }

  bool _isMember(String householdId) =>
      _backend._members[householdId]?.containsKey(uid) ?? false;

  void _requireMember(String householdId) {
    if (!_isMember(householdId)) {
      throw NotFoundException('Not a member of $householdId');
    }
  }

  Member _member(String name) =>
      Member(uid: uid, displayName: _cleanName(name), joinedAt: _clock.now());

  static String _cleanName(String raw) =>
      Member.cleanName(raw) ??
      (throw ValidationException('Invalid display name: "$raw"'));
}

/// Shared state behind one or more [InMemoryHouseholdRepository] instances.
final class InMemoryHouseholdBackend {
  final _households = <String, Household>{};
  final _members = <String, Map<String, Member>>{};
  final _changes = StreamController<void>.broadcast(sync: true);

  String _uniqueCode() {
    final used = _households.values.map((h) => h.joinCode).toSet();
    String code;
    do {
      code = JoinCode.generate();
    } while (used.contains(code));
    return code;
  }

  void _notify() => _changes.add(null);

  Stream<T> _watch<T>(T Function() read) => Stream<T>.multi((controller) {
    controller.add(read());
    final sub = _changes.stream.listen((_) => controller.add(read()));
    controller.onCancel = sub.cancel;
  });

  Future<void> dispose() => _changes.close();
}
