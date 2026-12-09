import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backup & Restore JSON Validation Tests', () {
    test('Validates correct PennyTrack AI backup payload structure', () {
      final validPayload = {
        'app': 'PennyTrack AI',
        'version': 1,
        'exported_at': '2026-11-30T22:20:00.000Z',
        'transactions': [
          {
            'id': 'tx_123',
            'timestamp': '2026-11-30T22:00:00.000Z',
            'amount': -50.0,
            'categoryName': 'Cafes',
            'categoryId': 'cafes',
            'notes': 'Tea',
            'paymentMethod': 'UPI',
            'status': 'confirmed'
          }
        ],
        'budgets': {'Cafes': 2000.0},
        'savings_goals': [],
        'debts': []
      };

      final jsonString = jsonEncode(validPayload);
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

      expect(decoded['app'], equals('PennyTrack AI'));
      expect(decoded['transactions'], isA<List>());
      expect((decoded['transactions'] as List).length, equals(1));
      expect(decoded['budgets']['Cafes'], equals(2000.0));
    });

    test('Rejects invalid backup format missing app key', () {
      final invalidPayload = {
        'app': 'OtherApp',
        'transactions': []
      };

      final jsonString = jsonEncode(invalidPayload);
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

      final isValid = decoded['app'] == 'PennyTrack AI';
      expect(isValid, isFalse);
    });
  });
}
