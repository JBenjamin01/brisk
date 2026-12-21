import 'dart:math';

import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JoinCode', () {
    test('generates valid codes without look-alike characters', () {
      final rng = Random(42);
      for (var i = 0; i < 200; i++) {
        final code = JoinCode.generate(rng);
        expect(code.length, JoinCode.length);
        expect(JoinCode.isValid(code), isTrue);
        expect(code, isNot(matches(RegExp('[01OIL]'))));
      }
    });

    test('normalizes user input', () {
      expect(JoinCode.normalize(' k7p2-qx9m '), 'K7P2QX9M');
      expect(JoinCode.isValid('k7p2 qx9m'), isTrue);
    });

    test('rejects wrong length or ambiguous characters', () {
      expect(JoinCode.isValid('K7P2QX9'), isFalse);
      expect(JoinCode.isValid('K7P2QX9MM'), isFalse);
      expect(JoinCode.isValid('K7P2QX0M'), isFalse);
      expect(JoinCode.isValid('K7P2QXIM'), isFalse);
    });

    test('formats as XXXX-XXXX', () {
      expect(JoinCode.format('K7P2QX9M'), 'K7P2-QX9M');
      expect(JoinCode.format('abc'), 'ABC');
    });
  });

  group('Household and Member', () {
    test('value equality and copyWith', () {
      const a = Household(id: 'h', name: 'Casa', joinCode: 'AAAABBBB');
      expect(a, const Household(id: 'h', name: 'Casa', joinCode: 'AAAABBBB'));
      expect(a.hashCode, a.copyWith().hashCode);
      expect(a.copyWith(joinCode: 'CCCCDDDD').joinCode, 'CCCCDDDD');
      expect(a.copyWith(name: 'Otra').name, 'Otra');
      expect(a.toString(), contains('Casa'));

      final at = DateTime(2026);
      final m = Member(uid: 'u', displayName: 'Ana', joinedAt: at);
      expect(m, Member(uid: 'u', displayName: 'Ana', joinedAt: at));
      expect(
        m.hashCode,
        Member(uid: 'u', displayName: 'Ana', joinedAt: at).hashCode,
      );
      expect(m.toString(), contains('Ana'));
    });

    test('cleanName validates display names', () {
      expect(Member.cleanName('  Ana   María '), 'Ana María');
      expect(Member.cleanName('   '), isNull);
      expect(Member.cleanName('x' * (Member.maxNameLength + 1)), isNull);
    });
  });

  group('Session', () {
    test('is in a household only with id and name', () {
      expect(Session.empty.isInHousehold, isFalse);
      expect(const Session(householdId: 'h').isInHousehold, isFalse);
      expect(
        const Session(householdId: 'h', displayName: 'Ana').isInHousehold,
        isTrue,
      );
      expect(const Session(householdId: 'h'), const Session(householdId: 'h'));
      expect(
        const Session(householdId: 'h').hashCode,
        const Session(householdId: 'h').hashCode,
      );
    });
  });
}
