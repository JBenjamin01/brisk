import 'dart:async';

import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/household_repository.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';
import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// [HouseholdRepository] backed by Firestore, acting as user [uid].
///
/// Layout and security: docs/architecture/data-model.md and security.md.
final class FirestoreHouseholdRepository implements HouseholdRepository {
  new(this._db, {required this.uid});

  final FirebaseFirestore _db;
  final String uid;

  static const _maxCodeAttempts = 5;

  DocumentReference<Map<String, dynamic>> _household(String id) =>
      _db.doc('households/$id');

  DocumentReference<Map<String, dynamic>> _code(String code) =>
      _db.doc('joinCodes/$code');

  CollectionReference<Map<String, dynamic>> _members(String id) =>
      _db.collection('households/$id/members');

  @override
  Future<Household> create({
    required String name,
    required String memberName,
  }) async {
    final displayName = _cleanName(memberName);
    final householdName = name.trim();
    final code = await _freshCode();
    final ref = _db.collection('households').doc();

    final batch = _db.batch()
      ..set(ref, {
        'name': householdName,
        'joinCode': code,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
      })
      ..set(_code(code), {'householdId': ref.id})
      ..set(_members(ref.id).doc(uid), {
        'displayName': displayName,
        'joinCode': code,
        'joinedAt': FieldValue.serverTimestamp(),
      });
    await _guard(batch.commit());
    return Household(id: ref.id, name: householdName, joinCode: code);
  }

  @override
  Future<Household> join({
    required String code,
    required String memberName,
  }) async {
    final displayName = _cleanName(memberName);
    final normalized = JoinCode.normalize(code);
    if (!JoinCode.isValid(normalized)) {
      throw NotFoundException('Invalid join code $normalized');
    }

    final lookup = await _guard(_code(normalized).get());
    final householdId = lookup.data()?['householdId'] as String?;
    if (householdId == null) {
      throw NotFoundException('No household uses code $normalized');
    }

    await _guard(
      _members(householdId).doc(uid).set({
        'displayName': displayName,
        'joinCode': normalized,
        'joinedAt': FieldValue.serverTimestamp(),
      }),
    );
    final snap = await _guard(_household(householdId).get());
    return _householdFrom(snap.id, snap.data()!);
  }

  @override
  Stream<Household?> watch(String householdId) => _household(householdId)
      .snapshots()
      .map((snap) => snap.exists ? _householdFrom(snap.id, snap.data()!) : null)
      .transform(_nullOnPermissionDenied());

  @override
  Stream<List<Member>> watchMembers(String householdId) => _members(householdId)
      .orderBy('joinedAt')
      .snapshots()
      .map(
        (snap) => [
          for (final doc in snap.docs) _memberFrom(doc.id, doc.data()),
        ],
      );

  @override
  Future<String> rotateCode(String householdId) async {
    final snap = await _guard(_household(householdId).get());
    final current = snap.data()?['joinCode'] as String?;
    if (current == null) {
      throw NotFoundException('Household $householdId not found');
    }

    final code = await _freshCode();
    final batch = _db.batch()
      ..update(_household(householdId), {'joinCode': code})
      ..set(_code(code), {'householdId': householdId})
      ..delete(_code(current));
    await _guard(batch.commit());
    return code;
  }

  @override
  Future<void> updateDisplayName(String householdId, String displayName) =>
      _guard(
        _members(householdId)
            .doc(uid)
            .update({'displayName': _cleanName(displayName)}),
      );

  @override
  Future<void> leave(String householdId) => _guard(
    (_db.batch()
          ..delete(_members(householdId).doc(uid))
          // Your photo leaves with you.
          ..delete(
            _db.doc('households/$householdId/photos/${PhotoIds.member(uid)}'),
          ))
        .commit(),
  );

  /// A code that no household is using right now.
  Future<String> _freshCode() async {
    for (var i = 0; i < _maxCodeAttempts; i++) {
      final code = JoinCode.generate();
      final existing = await _guard(_code(code).get());
      if (!existing.exists) return code;
    }
    throw const StorageException('Could not allocate a join code');
  }

  static Household _householdFrom(String id, Map<String, dynamic> data) =>
      Household(
        id: id,
        name: data['name'] as String? ?? '',
        joinCode: data['joinCode'] as String? ?? '',
      );

  static Member _memberFrom(String uid, Map<String, dynamic> data) => Member(
    uid: uid,
    displayName: data['displayName'] as String? ?? '',
    joinedAt:
        (data['joinedAt'] as Timestamp?)?.toDate() ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );

  static String _cleanName(String raw) =>
      Member.cleanName(raw) ??
      (throw ValidationException('Invalid display name: "$raw"'));

  /// After leaving, reads are denied by the rules: treat that as "no household".
  static StreamTransformer<Household?, Household?> _nullOnPermissionDenied() =>
      StreamTransformer.fromHandlers(
        handleError: (error, stack, sink) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            sink.add(null);
          } else {
            sink.addError(error, stack);
          }
        },
      );

  static Future<T> _guard<T>(Future<T> operation) async {
    try {
      return await operation;
    } on FirebaseException catch (e) {
      throw StorageException(e.message ?? e.code, cause: e);
    }
  }
}
