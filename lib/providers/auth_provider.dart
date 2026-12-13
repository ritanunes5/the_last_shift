import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  StreamSubscription<AuthState>? _authSubscription;

  Profile? profile;
  bool loading = false;
  String? error;

  bool isRecoveringPassword = false;

  AuthProvider() {
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      data,
    ) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        isRecoveringPassword = true;
        loadProfile();
        notifyListeners();
      }
    });
  }

  bool get isLoggedIn => _service.currentSession != null;
  bool get isAdmin => profile?.isAdmin ?? false;

  // Permissao local para aceder ao modo de teste.
  bool get canAccessAdminTest =>
      isLoggedIn &&
      isAdmin &&
      profile?.isBlocked == false &&
      !isRecoveringPassword;

  // Confirmacao da permissao diretamente no Supabase.
  Future<bool> verifyAdminTestAccess() async {
    if (!canAccessAdminTest) return false;

    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;

    if (userId == null) return false;

    try {
      final result = await client.rpc('is_admin');

      return result == true &&
          canAccessAdminTest &&
          client.auth.currentUser?.id == userId;
    } catch (error) {
      debugPrint('Erro ao verificar permissao de teste: $error');

      return false;
    }
  }

  Future<void> completePasswordRecovery() async {
    await loadProfile();
    isRecoveringPassword = false;
    notifyListeners();
  }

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
    isRecoveringPassword = false;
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

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
