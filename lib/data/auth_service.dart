import 'package:supabase_flutter/supabase_flutter.dart';

/// Вход, регистрация и выход. Экраны не обращаются к Supabase Auth напрямую.
class AuthService {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  User? get currentUser => _auth.currentUser;

  Future<AuthResponse> signIn(String email, String password) =>
      _auth.signInWithPassword(email: email.trim(), password: password);

  Future<AuthResponse> signUp(String email, String password, {String? name}) =>
      _auth.signUp(
        email: email.trim(),
        password: password,
        data: (name != null && name.trim().isNotEmpty)
            ? {'name': name.trim()}
            : null,
      );

  Future<void> signOut() => _auth.signOut();
}
