import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/api.dart';
import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/block/modes/gcm.dart';
import 'package:pointycastle/digests/sha256.dart';
import 'package:pointycastle/key_derivators/api.dart';
import 'package:pointycastle/key_derivators/pbkdf2.dart';
import 'package:pointycastle/macs/hmac.dart';

class InvalidPasswordOrCorruptedBackupException implements Exception {
  final String message;
  const InvalidPasswordOrCorruptedBackupException([this.message = 'Invalid password or corrupted backup file.']);

  @override
  String toString() => message;
}

class EncryptedBackupContainer {
  final String magic;
  final int version;
  final String algorithm;
  final String kdf;
  final int kdfIterations;
  final String saltBase64;
  final String ivBase64;
  final String tagBase64;
  final String ciphertextBase64;

  const EncryptedBackupContainer({
    required this.magic,
    required this.version,
    required this.algorithm,
    required this.kdf,
    required this.kdfIterations,
    required this.saltBase64,
    required this.ivBase64,
    required this.tagBase64,
    required this.ciphertextBase64,
  });

  Map<String, dynamic> toJson() => {
        'magic': magic,
        'version': version,
        'algorithm': algorithm,
        'kdf': kdf,
        'kdf_iterations': kdfIterations,
        'salt': saltBase64,
        'iv': ivBase64,
        'tag': tagBase64,
        'ciphertext': ciphertextBase64,
      };

  factory EncryptedBackupContainer.fromJson(Map<String, dynamic> json) {
    return EncryptedBackupContainer(
      magic: json['magic']?.toString() ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      algorithm: json['algorithm']?.toString() ?? 'AES-256-GCM',
      kdf: json['kdf']?.toString() ?? 'PBKDF2-HMAC-SHA256',
      kdfIterations: (json['kdf_iterations'] as num?)?.toInt() ?? 100000,
      saltBase64: json['salt']?.toString() ?? '',
      ivBase64: json['iv']?.toString() ?? '',
      tagBase64: json['tag']?.toString() ?? '',
      ciphertextBase64: json['ciphertext']?.toString() ?? '',
    );
  }
}

class BackupCryptoEngine {
  static const String magicHeader = 'PENNYTRACK_ENCRYPTED_BACKUP';
  static const int currentVersion = 1;
  static const int defaultIterations = 100000;

  /// Encrypts plain JSON payload string with user password using AES-256-GCM + PBKDF2-HMAC-SHA256
  static String encryptPayload({
    required String jsonPayload,
    required String password,
    Uint8List? customSalt,
    Uint8List? customIv,
    int iterations = defaultIterations,
  }) {
    if (password.trim().isEmpty) {
      throw ArgumentError('Password cannot be empty.');
    }

    final salt = customSalt ?? _generateRandomBytes(32); // 256-bit salt
    final iv = customIv ?? _generateRandomBytes(12); // 96-bit GCM IV

    final key = _deriveKey(password, salt, iterations: iterations);
    final plaintextBytes = Uint8List.fromList(utf8.encode(jsonPayload));

    // AES-256-GCM Encryption
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)),
      );

    final encryptedBytesWithTag = cipher.process(plaintextBytes);

    // GCM appends 16-byte (128-bit) authentication tag at the end of ciphertext
    final tagLength = 16;
    if (encryptedBytesWithTag.length < tagLength) {
      throw StateError('Encryption output error: tag missing.');
    }

    final ciphertextBytes = encryptedBytesWithTag.sublist(0, encryptedBytesWithTag.length - tagLength);
    final tagBytes = encryptedBytesWithTag.sublist(encryptedBytesWithTag.length - tagLength);

    final container = EncryptedBackupContainer(
      magic: magicHeader,
      version: currentVersion,
      algorithm: 'AES-256-GCM',
      kdf: 'PBKDF2-HMAC-SHA256',
      kdfIterations: iterations,
      saltBase64: base64.encode(salt),
      ivBase64: base64.encode(iv),
      tagBase64: base64.encode(tagBytes),
      ciphertextBase64: base64.encode(ciphertextBytes),
    );

    return const JsonEncoder.withIndent('  ').convert(container.toJson());
  }

  /// Decrypts encrypted container string with user password, validating authentication tag
  static String decryptPayload({
    required String containerJsonString,
    required String password,
  }) {
    if (password.trim().isEmpty) {
      throw const InvalidPasswordOrCorruptedBackupException('Password cannot be empty.');
    }

    Map<String, dynamic> jsonMap;
    try {
      final decoded = jsonDecode(containerJsonString);
      if (decoded is! Map<String, dynamic>) {
        throw const InvalidPasswordOrCorruptedBackupException('Invalid backup file structure.');
      }
      jsonMap = decoded;
    } catch (e) {
      if (e is InvalidPasswordOrCorruptedBackupException) rethrow;
      throw InvalidPasswordOrCorruptedBackupException('Corrupted backup file: Not valid JSON (${e.toString()})');
    }

    final container = EncryptedBackupContainer.fromJson(jsonMap);

    // Header validation (Section 3: Reject invalid headers / unsupported version)
    if (container.magic != magicHeader) {
      throw const InvalidPasswordOrCorruptedBackupException('Invalid backup file header. Not a PennyTrack AI encrypted backup.');
    }

    if (container.version > currentVersion) {
      throw InvalidPasswordOrCorruptedBackupException('Unsupported backup version (${container.version}). Please update PennyTrack AI.');
    }

    try {
      final salt = base64.decode(container.saltBase64);
      final iv = base64.decode(container.ivBase64);
      final tag = base64.decode(container.tagBase64);
      final ciphertext = base64.decode(container.ciphertextBase64);

      if (salt.length < 16 || iv.length < 8 || tag.length != 16) {
        throw const InvalidPasswordOrCorruptedBackupException('Invalid backup cryptographic metadata length.');
      }

      final key = _deriveKey(password, salt, iterations: container.kdfIterations);

      // Reconstruct combined ciphertext + tag for GCM decryption
      final combinedBytes = Uint8List(ciphertext.length + tag.length)
        ..setAll(0, ciphertext)
        ..setAll(ciphertext.length, tag);

      final cipher = GCMBlockCipher(AESEngine())
        ..init(
          false,
          AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)),
        );

      final decryptedBytes = cipher.process(combinedBytes);
      return utf8.decode(decryptedBytes);
    } catch (e) {
      if (e is InvalidPasswordOrCorruptedBackupException) rethrow;
      throw const InvalidPasswordOrCorruptedBackupException('Authentication failed. Wrong password or corrupted ciphertext/tag.');
    }
  }

  // --- Helpers ---

  static Uint8List _deriveKey(String password, Uint8List salt, {int iterations = defaultIterations}) {
    final pkcs = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, 32)); // 256-bit key
    return pkcs.process(Uint8List.fromList(utf8.encode(password)));
  }

  static Uint8List _generateRandomBytes(int length) {
    final random = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  }
}
