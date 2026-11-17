import 'package:flutter/foundation.dart';

import '../models/profile.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  Profile? profile;
  bool loading = false;
  String? error;

  bool get isLoggedIn => _service.currentSession != null;
  bool get isAdmin => profile?.isAdmin ?? false;

  Future<void> loadProfile() async {
    try {
      profile = await _service.fetchMyProfile();
    } catch (_) {
      profile = null;
    }
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    return _run(() async {
      await _service.signIn(email: email, password: password);
      await loadProfile();
      if (profile?.isBlocked ?? false) {
        await _service.signOut();
        profile = null;
        throw Exception('Conta bloqueada. Contacta um administrador.');
      }
    });
  }

  Future<bool> signUp(String email, String password, String username) async {
    return _run(() async {
      await _service.signUp(
        email: email,
        password: password,
        username: username,
      );
      await loadProfile();
    });
  }

  Future<bool> resetPassword(String email) async {
    return _run(() => _service.resetPassword(email));
  }

  Future<void> signOut() async {
    await _service.signOut();
    profile = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await action();
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      loading = false;
      notifyListeners();
      return false;
    }
  }
}