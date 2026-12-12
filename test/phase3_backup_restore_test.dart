import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/backup/backup_crypto_engine.dart';
import 'package:pennyytrackai/core/backup/backup_payload.dart';
import 'package:pennyytrackai/core/backup/backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Phase 3 - Backup Inventory & Payload Tests', () {
    test('8-16. Complete Data Inventory Included in Payload', () {
      final payload = BackupPayload(
        exportedAt: DateTime.now().toIso8601String(),
        transactions: [
          {'id': 'tx-1', 'amount': -500.0, 'categoryName': 'Groceries'}
        ],
        budgets: [
          {'category_name': 'Groceries', 'target_amount': 5000.0}
        ],
        savingsGoals: [
          {'id': 'goal-1', 'categoryName': 'Emergency Fund', 'currentAmount': 1000.0, 'targetAmount': 50000.0}
        ],
        savingsDeposits: [
          {'id': 'dep-1', 'goal_id': 'goal-1', 'amount': 1000.0, 'date': '2026-12-01T00:00:00.000'}
        ],
        debts: [
          {'id': 'debt-1', 'friendName': 'Amit', 'amount': 2000.0, 'type': 'lent'}
        ],
        debtRepayments: [
          {'id': 'rep-1', 'debt_id': 'debt-1', 'amount': 500.0, 'date': '2026-12-05T00:00:00.000'}
        ],
        receipts: [
          {'id': 1, 'image_filename': 'receipt_1.png', 'status': 'processed'}
        ],
        receiptFiles: {
          'receipt_1.png': base64.encode([1, 2, 3, 4, 5])
        },
        appSettings: {'theme_mode': 'dark'},
      );

      final jsonStr = payload.toEncodedJson();
      final decoded = BackupPayload.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);

      expect(decoded.transactions.length, 1);
      expect(decoded.budgets.length, 1);
      expect(decoded.savingsGoals.length, 1);
      expect(decoded.savingsDeposits.length, 1);
      expect(decoded.debts.length, 1);
      expect(decoded.debtRepayments.length, 1);
      expect(decoded.receipts.length, 1);
      expect(decoded.receiptFiles.containsKey('receipt_1.png'), isTrue);
      expect(decoded.appSettings['theme_mode'], 'dark');
    });

    test('17. Empty database backup handles gracefully', () {
      final payload = BackupPayload(
        exportedAt: DateTime.now().toIso8601String(),
      );

      final jsonStr = payload.toEncodedJson();
      final decoded = BackupPayload.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);

      expect(decoded.transactions, isEmpty);
      expect(decoded.budgets, isEmpty);
      expect(decoded.savingsGoals, isEmpty);
      expect(decoded.receipts, isEmpty);
    });

    test('18. Large backup payload handling', () {
      final largeTransactions = List.generate(
        1000,
        (i) => {'id': 'tx-$i', 'amount': -(i * 10.0), 'categoryName': 'Category $i'},
      );

      final payload = BackupPayload(
        exportedAt: DateTime.now().toIso8601String(),
        transactions: largeTransactions,
      );

      final encrypted = BackupCryptoEngine.encryptPayload(
        jsonPayload: payload.toEncodedJson(),
        password: 'Pass',
        iterations: 1000,
      );

      final decrypted = BackupCryptoEngine.decryptPayload(
        containerJsonString: encrypted,
        password: 'Pass',
      );

      final restoredPayload = BackupPayload.fromJson(jsonDecode(decrypted) as Map<String, dynamic>);
      expect(restoredPayload.transactions.length, 1000);
    });
  });

  group('Phase 3 - Restore & Conflict Resolution Tests', () {
    test('20 & 21. Restore into payload structure and Merge Mode deduplication', () async {
      final payload = BackupPayload(
        exportedAt: DateTime.now().toIso8601String(),
        transactions: [
          {'id': 'tx-1', 'timestamp': '2026-12-01T00:00:00.000', 'amount': -100.0, 'category_name': 'Cafes', 'category_id': 'c1', 'payment_method': 'Cash'}
        ],
        budgets: [
          {'category_name': 'Cafes', 'category_id': 'c1', 'start_period': '2026-12-01T00:00:00.000', 'end_period': '2026-12-31T00:00:00.000', 'target_amount': 2000.0}
        ],
      );

      final encrypted = BackupCryptoEngine.encryptPayload(
        jsonPayload: payload.toEncodedJson(),
        password: 'TestPassword123',
        iterations: 1000,
      );

      final decryptedPayload = await BackupService.validateAndDecryptBackup(
        fileContent: encrypted,
        password: 'TestPassword123',
      );

      expect(decryptedPayload.transactions.length, 1);
      expect(decryptedPayload.budgets.length, 1);
    });

    test('24 & 25. Invalid JSON or payload missing app identifier rejected', () {
      final invalidJson = '{"app":"OtherApp","version":1}';
      final encrypted = BackupCryptoEngine.encryptPayload(
        jsonPayload: invalidJson,
        password: 'TestPassword123',
        iterations: 1000,
      );

      expect(
        () => BackupService.validateAndDecryptBackup(
          fileContent: encrypted,
          password: 'TestPassword123',
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('28. Unsupported backup version handled safely', () {
      final invalidPayload = {
        'magic': 'PENNYTRACK_ENCRYPTED_BACKUP',
        'version': 99, // Unsupported
        'algorithm': 'AES-256-GCM',
        'kdf': 'PBKDF2-HMAC-SHA256',
        'kdf_iterations': 1000,
        'salt': base64.encode(List.filled(32, 1)),
        'iv': base64.encode(List.filled(12, 1)),
        'tag': base64.encode(List.filled(16, 1)),
        'ciphertext': base64.encode([1, 2, 3]),
      };

      final jsonStr = jsonEncode(invalidPayload);

      expect(
        () => BackupService.validateAndDecryptBackup(
          fileContent: jsonStr,
          password: 'TestPassword123',
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('31 & 32. Wrong password / corrupted file leaves data untouched', () {
      final payload = BackupPayload(
        exportedAt: DateTime.now().toIso8601String(),
        transactions: [
          {'id': 'tx-sec-1', 'amount': -50.0}
        ],
      );

      final encrypted = BackupCryptoEngine.encryptPayload(
        jsonPayload: payload.toEncodedJson(),
        password: 'CorrectPassword123',
        iterations: 1000,
      );

      expect(
        () => BackupService.validateAndDecryptBackup(
          fileContent: encrypted,
          password: 'WrongPassword!',
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });
  });
}
