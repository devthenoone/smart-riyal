import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/secure_storage_service.dart';

/// Global authentication state for Smart Riyal.
///
/// Consumed by screens via `context.watch<AuthProvider>()` or
/// `Provider.of<AuthProvider>(context)`.
class AuthProvider extends ChangeNotifier {
  AuthProvider();

  // -------------------------------------------------------------------------
  // State
  // -------------------------------------------------------------------------

  bool _isLoading = false;
  bool _isLoggedIn = false;
  UserModel? _currentUser;
  String? _error;

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  UserModel? get currentUser => _currentUser;
  String? get error => _error;

  final _auth = AuthService.instance;
  final _api = ApiService.instance;
  final _storage = SecureStorageService.instance;

  // -------------------------------------------------------------------------
  // Init — called at app startup
  // -------------------------------------------------------------------------

  /// Checks for a stored token and restores the session if found.
  Future<void> init() async {
    _setLoading(true);
    try {
      final loggedIn = await _auth.isLoggedIn();
      if (loggedIn) {
        final userId = await _storage.getUserId();
        if (userId != null) {
          await _loadUser(userId);
        }
        _isLoggedIn = true;
      }
    } catch (_) {
      // Could not restore session — stay logged out.
      _isLoggedIn = false;
    } finally {
      _setLoading(false);
    }
  }

  // -------------------------------------------------------------------------
  // Login — email
  // -------------------------------------------------------------------------

  Future<bool> loginEmail(String email, String password) async {
    _clearError();
    _setLoading(true);
    try {
      final response = await _auth.loginWithEmail(email, password);
      _currentUser = response.user;
      if (_currentUser == null && response.userId.isNotEmpty) {
        await _loadUser(response.userId);
      }
      _isLoggedIn = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // -------------------------------------------------------------------------
  // Login — Google
  // -------------------------------------------------------------------------

  Future<bool> loginGoogle() async {
    _clearError();
    _setLoading(true);
    try {
      final response = await _auth.loginWithGoogle();
      _currentUser = response.user;
      if (_currentUser == null && response.userId.isNotEmpty) {
        await _loadUser(response.userId);
      }
      _isLoggedIn = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // -------------------------------------------------------------------------
  // Login — Apple
  // -------------------------------------------------------------------------

  Future<bool> loginApple() async {
    _clearError();
    _setLoading(true);
    try {
      final response = await _auth.loginWithApple();
      _currentUser = response.user;
      if (_currentUser == null && response.userId.isNotEmpty) {
        await _loadUser(response.userId);
      }
      _isLoggedIn = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // -------------------------------------------------------------------------
  // Registration
  // -------------------------------------------------------------------------

  Future<bool> register({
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
    _clearError();
    _setLoading(true);
    try {
      final response = await _auth.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
        salary: salary,
        rent: rent,
        mobileBill: mobileBill,
        internetBill: internetBill,
        lifestyleType: lifestyleType,
        goalSavings: goalSavings,
      );
      _currentUser = response.user;
      if (_currentUser == null && response.userId.isNotEmpty) {
        await _loadUser(response.userId);
      }
      _isLoggedIn = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // -------------------------------------------------------------------------
  // Logout
  // -------------------------------------------------------------------------

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _auth.logout();
    } catch (_) {
      // Proceed with local cleanup even if server call fails.
    } finally {
      _isLoggedIn = false;
      _currentUser = null;
      _error = null;
      _setLoading(false);
      notifyListeners();
    }
  }

  // -------------------------------------------------------------------------
  // Private helpers
  // -------------------------------------------------------------------------

  Future<void> _loadUser(String userId) async {
    try {
      final data = await _api.get('/user/$userId');
      if (data != null) {
        _currentUser = UserModel.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {
      // Non-fatal: user profile may not be available offline.
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  void clearError() {
    _clearError();
    notifyListeners();
  }
}
