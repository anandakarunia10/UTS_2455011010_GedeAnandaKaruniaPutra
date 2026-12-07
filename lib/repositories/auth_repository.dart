import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';

class AuthRepository {
  final AuthService _authService = AuthService();

  User? get currentUser => _authService.currentUser;

  Session? get currentSession => _authService.currentSession;

  Stream<AuthState> get authStateChanges => _authService.authStateChanges;

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return await _authService.signInWithEmail(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    return await _authService.signUpWithEmail(
      email: email,
      password: password,
      fullName: fullName,
    );
  }

  Future<void> logout() async {
    await _authService.signOut();
  }
}
