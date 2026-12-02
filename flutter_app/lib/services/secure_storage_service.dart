import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants/app_constants.dart';

/// Wraps [FlutterSecureStorage] to provide typed, key-safe access to all
/// secrets that Smart Riyal needs to persist.
///
/// Platform behaviour:
/// - iOS: data written into the Keychain (encrypted at rest by the OS).
/// - Android: data written into EncryptedSharedPreferences (AES-256 via
///   Android Keystore).
///
/// SECURITY NOTES:
/// - Never log values read from this service.
/// - Never store the raw user password — only the derived encryption key.
/// - [clearAll] must be called on logout to ensure no residual secrets remain.
class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    // Android: use EncryptedSharedPreferences backed by Android Keystore.
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    // iOS: accessible only when device is unlocked (strictest option).
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // -------------------------------------------------------------------------
  // Auth token
  // -------------------------------------------------------------------------

  Future<void> saveToken(String token) async {
    await _storage.write(key: kKeyToken, value: token);
  }

  Future<String?> getToken() async {
    return _storage.read(key: kKeyToken);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: kKeyToken);
  }

  // -------------------------------------------------------------------------
  // User ID
  // -------------------------------------------------------------------------

  Future<void> saveUserId(String id) async {
    await _storage.write(key: kKeyUserId, value: id);
  }

  Future<String?> getUserId() async {
    return _storage.read(key: kKeyUserId);
  }

  Future<void> deleteUserId() async {
    await _storage.delete(key: kKeyUserId);
  }

  // -------------------------------------------------------------------------
  // Encryption key (derived from password — NEVER the password itself)
  // -------------------------------------------------------------------------

  Future<void> saveEncryptionKey(String key) async {
    await _storage.write(key: kKeyEncryptionKey, value: key);
  }

  Future<String?> getEncryptionKey() async {
    return _storage.read(key: kKeyEncryptionKey);
  }

  Future<void> deleteEncryptionKey() async {
    await _storage.delete(key: kKeyEncryptionKey);
  }

  // -------------------------------------------------------------------------
  // Phone number
  // -------------------------------------------------------------------------

  Future<void> savePhone(String phone) async {
    await _storage.write(key: kKeyPhone, value: phone);
  }

  Future<String?> getPhone() async {
    return _storage.read(key: kKeyPhone);
  }

  Future<void> deletePhone() async {
    await _storage.delete(key: kKeyPhone);
  }

  // -------------------------------------------------------------------------
  // Logout helper — wipes all secrets
  // -------------------------------------------------------------------------

  /// Deletes every Smart Riyal secret from the secure enclave / Keychain.
  /// Call this on every logout path (manual, token expiry, etc.).
  Future<void> clearAll() async {
    await Future.wait([
      deleteToken(),
      deleteUserId(),
      deleteEncryptionKey(),
      deletePhone(),
    ]);
  }
}
