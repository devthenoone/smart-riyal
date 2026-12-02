import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../models/auth_response_model.dart';
import 'api_service.dart';
import 'encryption_service.dart';
import 'secure_storage_service.dart';

/// Handles all authentication flows for Smart Riyal.
///
/// SECURITY NOTES:
/// - Passwords are NEVER stored. The derived encryption key is stored in Keychain.
/// - Tokens come exclusively from API responses and are persisted in [SecureStorageService].
/// - Google / Apple OAuth tokens are handled by their respective SDKs — we only
///   forward the opaque ID token to the backend for server-side validation.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _api = ApiService.instance;
  final _storage = SecureStorageService.instance;
  final _enc = EncryptionService.instance;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  // -------------------------------------------------------------------------
  // Email / password
  // -------------------------------------------------------------------------

  /// Signs in with [email] and [password].
  ///
  /// On success:
  /// 1. Derives an AES-256 key from the password using PBKDF2 (client-side only).
  /// 2. Saves the token and derived key to Keychain / EncryptedSharedPrefs.
  ///
  /// Returns the full [AuthResponse].
  Future<AuthResponse> loginWithEmail(String email, String password) async {
    final data = await _api.post('/auth/login', {
      'email': email.trim().toLowerCase(),
      'password': password,
    });

    final response = AuthResponse.fromJson(data as Map<String, dynamic>);

    // Derive and store encryption key from password — password is then discarded.
    final salt = _enc.generateSalt();
    final key = _enc.deriveKey(password, salt);

    await Future.wait([
      _storage.saveToken(response.token),
      _storage.saveUserId(response.userId),
      _storage.saveEncryptionKey(key),
    ]);

    return response;
  }

  // -------------------------------------------------------------------------
  // Google OAuth
  // -------------------------------------------------------------------------

  /// Signs in via Google, then validates the ID token server-side.
  Future<AuthResponse> loginWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw const ApiException('Google sign-in was cancelled.');
    }

    final auth = await googleUser.authentication;
    final idToken = auth.idToken;
    if (idToken == null) {
      throw const ApiException('Failed to obtain Google ID token.');
    }

    final data = await _api.post('/auth/google', {'id_token': idToken});
    final response = AuthResponse.fromJson(data as Map<String, dynamic>);

    await Future.wait([
      _storage.saveToken(response.token),
      _storage.saveUserId(response.userId),
    ]);

    return response;
  }

  // -------------------------------------------------------------------------
  // Apple Sign In (iOS / macOS)
  // -------------------------------------------------------------------------

  /// Signs in via Apple, then validates the identity token server-side.
  Future<AuthResponse> loginWithApple() async {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final identityToken = credential.identityToken;
    if (identityToken == null) {
      throw const ApiException('Failed to obtain Apple identity token.');
    }

    final data = await _api.post('/auth/apple', {
      'identity_token': identityToken,
      if (credential.email != null) 'email': credential.email,
      if (credential.givenName != null) 'first_name': credential.givenName,
      if (credential.familyName != null) 'last_name': credential.familyName,
    });

    final response = AuthResponse.fromJson(data as Map<String, dynamic>);

    await Future.wait([
      _storage.saveToken(response.token),
      _storage.saveUserId(response.userId),
    ]);

    return response;
  }

  // -------------------------------------------------------------------------
  // Registration
  // -------------------------------------------------------------------------

  /// Registers a new account and stores credentials on success.
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required double salary,
    double? rent,
    double? mobileBill,
    double? internetBill,
    String? lifestyleType,
    double? goalSavings,
  }) async {
    final data = await _api.post('/auth/register', {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'phone': phone,
      'salary': salary,
      if (rent != null) 'rent': rent,
      if (mobileBill != null) 'mobile_bill': mobileBill,
      if (internetBill != null) 'internet_bill': internetBill,
      if (lifestyleType != null) 'lifestyle_type': lifestyleType,
      if (goalSavings != null) 'goal_savings': goalSavings,
    });

    final response = AuthResponse.fromJson(data as Map<String, dynamic>);

    // Derive key from password, then forget the password.
    final salt = _enc.generateSalt();
    final key = _enc.deriveKey(password, salt);

    await Future.wait([
      _storage.saveToken(response.token),
      _storage.saveUserId(response.userId),
      _storage.saveEncryptionKey(key),
      _storage.savePhone(phone),
    ]);

    return response;
  }

  // -------------------------------------------------------------------------
  // OTP
  // -------------------------------------------------------------------------

  /// Sends an OTP to [phone] (format: `+974XXXXXXXX`).
  Future<void> sendOtp(String phone) async {
    await _api.post('/auth/send-otp', {'phone': phone});
  }

  /// Verifies an OTP. Returns backend response on success.
  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final data = await _api.post('/auth/verify-otp', {
      'phone': phone,
      'otp': otp,
    });
    return data as Map<String, dynamic>;
  }

  // -------------------------------------------------------------------------
  // Session management
  // -------------------------------------------------------------------------

  /// Clears all locally stored secrets. Call on every logout path.
  Future<void> logout() async {
    await Future.wait([
      _storage.clearAll(),
      _googleSignIn.signOut(),
    ]);
  }

  /// Returns [true] if a token is stored (i.e., a session exists).
  /// Does NOT validate the token with the server.
  Future<bool> isLoggedIn() async {
    final token = await _storage.getToken();
    return token != null && token.isNotEmpty;
  }
}
