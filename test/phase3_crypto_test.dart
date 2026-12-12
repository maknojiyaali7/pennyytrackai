import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/backup/backup_crypto_engine.dart';

void main() {
  group('Phase 3 - Encrypted Backup Architecture (AES-256-GCM + PBKDF2-HMAC-SHA256)', () {
    const testPassword = 'StrongTestPassword123!';
    const samplePayload = '{"app":"PennyTrack AI","version":1,"transactions":[{"id":"tx1","amount":-50.0}]}';

    test('1. Correct password decrypts backup', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      final decrypted = BackupCryptoEngine.decryptPayload(
        containerJsonString: encryptedContainer,
        password: testPassword,
      );

      expect(decrypted, equals(samplePayload));
    });

    test('2. Wrong password rejected', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      expect(
        () => BackupCryptoEngine.decryptPayload(
          containerJsonString: encryptedContainer,
          password: 'WrongPassword!',
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('3. Modified ciphertext rejected', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      final decodedMap = jsonDecode(encryptedContainer) as Map<String, dynamic>;
      final ciphertextBytes = base64.decode(decodedMap['ciphertext'] as String);
      ciphertextBytes[0] = ciphertextBytes[0] ^ 0xFF; // Flip bits
      decodedMap['ciphertext'] = base64.encode(ciphertextBytes);

      final tamperedContainer = jsonEncode(decodedMap);

      expect(
        () => BackupCryptoEngine.decryptPayload(
          containerJsonString: tamperedContainer,
          password: testPassword,
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('4. Modified authentication tag rejected', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      final decodedMap = jsonDecode(encryptedContainer) as Map<String, dynamic>;
      final tagBytes = base64.decode(decodedMap['tag'] as String);
      tagBytes[0] = tagBytes[0] ^ 0xFF;
      decodedMap['tag'] = base64.encode(tagBytes);

      final tamperedContainer = jsonEncode(decodedMap);

      expect(
        () => BackupCryptoEngine.decryptPayload(
          containerJsonString: tamperedContainer,
          password: testPassword,
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('5. Invalid nonce/IV rejected or failed auth', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      final decodedMap = jsonDecode(encryptedContainer) as Map<String, dynamic>;
      final ivBytes = base64.decode(decodedMap['iv'] as String);
      ivBytes[0] = ivBytes[0] ^ 0xFF;
      decodedMap['iv'] = base64.encode(ivBytes);

      final tamperedContainer = jsonEncode(decodedMap);

      expect(
        () => BackupCryptoEngine.decryptPayload(
          containerJsonString: tamperedContainer,
          password: testPassword,
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('6. Invalid backup header rejected', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      final decodedMap = jsonDecode(encryptedContainer) as Map<String, dynamic>;
      decodedMap['magic'] = 'SOME_OTHER_APP_HEADER';
      final tamperedContainer = jsonEncode(decodedMap);

      expect(
        () => BackupCryptoEngine.decryptPayload(
          containerJsonString: tamperedContainer,
          password: testPassword,
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });

    test('7. Unsupported encryption version rejected', () {
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: samplePayload,
        password: testPassword,
      );

      final decodedMap = jsonDecode(encryptedContainer) as Map<String, dynamic>;
      decodedMap['version'] = 99; // Future version
      final tamperedContainer = jsonEncode(decodedMap);

      expect(
        () => BackupCryptoEngine.decryptPayload(
          containerJsonString: tamperedContainer,
          password: testPassword,
        ),
        throwsA(isA<InvalidPasswordOrCorruptedBackupException>()),
      );
    });
  });
}
