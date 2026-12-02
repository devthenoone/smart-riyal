import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// Client-side AES-256-CBC encryption service.
///
/// SECURITY NOTES:
/// - Encryption keys are derived from the user's password via PBKDF2 (100 000 iterations, SHA-256).
/// - The derived key is NEVER sent to the server or written to plain storage.
/// - Plaintext passwords are NEVER logged or persisted beyond the derive-key call.
/// - Salt is stored alongside the ciphertext so decryption is self-contained.
class EncryptionService {
  EncryptionService._();
  static final EncryptionService instance = EncryptionService._();

  // PBKDF2 parameters
  static const int _iterations = 100000;
  static const int _keyLength = 32; // 256 bits for AES-256
  static const int _saltLength = 16; // 128-bit salt

  // ---------------------------------------------------------------------------
  // Key derivation
  // ---------------------------------------------------------------------------

  /// Derives a 32-byte AES key from [password] and a hex [salt] using
  /// PBKDF2-HMAC-SHA256 with [_iterations] rounds.
  ///
  /// Returns the key as a base64-encoded string for safe storage in
  /// [SecureStorageService].
  String deriveKey(String password, String salt) {
    final saltBytes = _hexToBytes(salt);
    final passwordBytes = utf8.encode(password);
    final key = _pbkdf2HmacSha256(passwordBytes, saltBytes, _iterations, _keyLength);
    return base64.encode(key);
  }

  // ---------------------------------------------------------------------------
  // Encryption / Decryption
  // ---------------------------------------------------------------------------

  /// Encrypts [plaintext] using AES-256-CBC.
  ///
  /// [keyBase64] must be a base64-encoded 32-byte key (from [deriveKey]).
  /// Returns a base64 string with the IV prepended: `base64(iv + ciphertext)`.
  String encrypt(String plaintext, String keyBase64) {
    final keyBytes = base64.decode(keyBase64);
    final iv = enc.IV.fromSecureRandom(16);
    final key = enc.Key(Uint8List.fromList(keyBytes));
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);

    // Prepend IV so we can recover it during decryption.
    final combined = Uint8List(_saltLength + encrypted.bytes.length)
      ..setAll(0, iv.bytes)
      ..setAll(_saltLength, encrypted.bytes);
    return base64.encode(combined);
  }

  /// Decrypts a ciphertext produced by [encrypt].
  ///
  /// Expects [cipherBase64] to be `base64(iv + ciphertext)` and [keyBase64]
  /// to be a base64-encoded 32-byte key.
  String decrypt(String cipherBase64, String keyBase64) {
    final combined = base64.decode(cipherBase64);
    if (combined.length < _saltLength) {
      throw ArgumentError('Ciphertext is too short to contain IV.');
    }
    final iv = enc.IV(Uint8List.fromList(combined.sublist(0, _saltLength)));
    final cipherBytes =
        enc.Encrypted(Uint8List.fromList(combined.sublist(_saltLength)));
    final keyBytes = base64.decode(keyBase64);
    final key = enc.Key(Uint8List.fromList(keyBytes));
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    return encrypter.decrypt(cipherBytes, iv: iv);
  }

  // ---------------------------------------------------------------------------
  // Salt generation
  // ---------------------------------------------------------------------------

  /// Generates a cryptographically random 16-byte salt encoded as a hex string.
  String generateSalt() {
    final random = Random.secure();
    final bytes = Uint8List(_saltLength);
    for (int i = 0; i < _saltLength; i++) {
      bytes[i] = random.nextInt(256);
    }
    return _bytesToHex(bytes);
  }

  // ---------------------------------------------------------------------------
  // PBKDF2 (pure Dart — no FFI dependency)
  // ---------------------------------------------------------------------------

  /// PBKDF2-HMAC-SHA256 implementation following RFC 2898.
  Uint8List _pbkdf2HmacSha256(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    final hmac = Hmac(sha256, password);
    final blockCount = (keyLength / 32).ceil(); // SHA-256 output = 32 bytes
    final result = Uint8List(blockCount * 32);

    for (int block = 1; block <= blockCount; block++) {
      // U1 = PRF(password, salt || INT(i))
      final saltWithBlock = Uint8List(salt.length + 4)
        ..setAll(0, salt)
        ..[salt.length] = (block >> 24) & 0xFF
        ..[salt.length + 1] = (block >> 16) & 0xFF
        ..[salt.length + 2] = (block >> 8) & 0xFF
        ..[salt.length + 3] = block & 0xFF;

      var u = Uint8List.fromList(hmac.convert(saltWithBlock).bytes);
      final xorResult = Uint8List.fromList(u);

      for (int i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (int j = 0; j < 32; j++) {
          xorResult[j] ^= u[j];
        }
      }

      final offset = (block - 1) * 32;
      result.setAll(offset, xorResult);
    }

    return Uint8List.fromList(result.sublist(0, keyLength));
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static Uint8List _hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (int i = 0; i < result.length; i++) {
      result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return result;
  }

  static String _bytesToHex(Uint8List bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
