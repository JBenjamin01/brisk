import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ServiceValidation.parseCost', () {
    test('accepts whole amounts and up to two decimals with dot or comma', () {
      expect(ServiceValidation.parseCost('120'), 120);
      expect(ServiceValidation.parseCost(' 120.5 '), 120.5);
      expect(ServiceValidation.parseCost('120,50'), 120.5);
    });

    test('rejects anything else', () {
      for (final text in ['', 'abc', '1.2.3', '12.345', '-4', '1,000.50']) {
        expect(ServiceValidation.parseCost(text), isNull, reason: text);
      }
    });
  });

  test('cleanNote trims and drops empty notes', () {
    expect(ServiceValidation.cleanNote('  Taller  '), 'Taller');
    expect(ServiceValidation.cleanNote('   '), isNull);
    expect(ServiceValidation.cleanNote(null), isNull);
  });

  test('range checks match the security rules', () {
    expect(ServiceValidation.isValidOdometer(null), isTrue);
    expect(ServiceValidation.isValidOdometer(0), isTrue);
    expect(ServiceValidation.isValidOdometer(2000000), isTrue);
    expect(ServiceValidation.isValidOdometer(2000001), isFalse);
    expect(ServiceValidation.isValidOdometer(-1), isFalse);
    expect(ServiceValidation.isValidCost(10000000), isTrue);
    expect(ServiceValidation.isValidCost(-0.5), isFalse);
    expect(ServiceValidation.isValidNote('x' * 200), isTrue);
    expect(ServiceValidation.isValidNote('x' * 201), isFalse);
  });
}
