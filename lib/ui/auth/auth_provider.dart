import 'package:flutter/foundation.dart';
import '../../data/model/user_model.dart';
import '../../data/repository/auth_repository.dart';

import '../../data/utils/widget_sync_manager.dart';
import '../../data/utils/app_log.dart';
import '../../data/utils/fcm_service.dart';

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
  loadFailed,
}

class AuthProvider with ChangeNotifier {
  final AuthRepository _repository;

  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> checkAuthSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      final currentFirebaseUser = _repository.currentFirebaseUser;
      if (currentFirebaseUser != null) {
        _user = await _repository.getUserProfile(currentFirebaseUser.uid);
        _status = (_user != null) ? AuthStatus.authenticated : AuthStatus.loadFailed;
      } else {
        _status = AuthStatus.unauthenticated;
        _user = null;
      }
    } catch (e) {
      _errorMessage = e.toString();
      // Jangan langsung unauthenticated jika sesi ada tapi jaringan lambat / gagal load profile (H3)
      _status = (_repository.currentFirebaseUser != null)
          ? AuthStatus.loadFailed
          : AuthStatus.unauthenticated;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      _user = await _repository.login(email: email, password: password);
      _status = AuthStatus.authenticated;
      await FcmService.syncTokenForCurrentUser();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      _user = await _repository.register(
        name: name,
        email: email,
        password: password,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      // Token harus tersimpan sejak akun dibuat, bukan menunggu
      // startup/login berikutnya (celah uji dua HP 10 Des 2026).
      await FcmService.syncTokenForCurrentUser();
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _repository.logout();
      await WidgetSyncManager.clearWidgetData();
      _user = null;
      _status = AuthStatus.unauthenticated;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Kosongkan coupleId lokal setelah ruang dihapus (D-27),
  /// agar routing berikutnya masuk ke CoupleSetupScreen.
  void clearCoupleId() {
    if (_user == null) return;
    _user = UserModel(
      uid: _user!.uid,
      name: _user!.name,
      email: _user!.email,
      coupleId: null,
      createdAt: _user!.createdAt,
    );
    notifyListeners();
  }

  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    _clearError();
    try {
      await _repository.sendPasswordResetEmail(email.trim());
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _parseAuthError(dynamic error) {
    final msg = error.toString();
    AppLog.error('Auth', 'Error details', msg);
    if (msg.contains('user-not-found') || msg.contains('wrong-password') || msg.contains('invalid-credential')) {
      return 'Email atau password salah';
    } else if (msg.contains('email-already-in-use')) {
      return 'Email ini sudah terdaftar';
    } else if (msg.contains('weak-password')) {
      return 'Password minimal 6 karakter';
    } else if (msg.contains('invalid-email')) {
      return 'Format email tidak valid';
    } else if (msg.contains('network-request-failed')) {
      return 'Gagal terhubung ke jaringan';
    }
    return 'Error: $msg';
  }
}
