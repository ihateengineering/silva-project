import 'package:firebase_auth/firebase_auth.dart';

/// Вход и выход. Экраны не обращаются к FirebaseAuth напрямую.
class AuthService {
  final _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() => _auth.signOut();
}
