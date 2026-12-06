import 'package:supabase_flutter/supabase_flutter.dart';

/// Where the password reset email link opens the app. Add this to
/// Supabase > Authentication > URL Configuration > Redirect URLs.
const passwordResetRedirect = 'lk.ac.ruh.lifeflow://reset-password';

/// Thin wrapper around Supabase Auth used by the rest of the app.
class AuthRepository {
  AuthRepository(this._auth);

  final GoTrueClient _auth;

  User? get currentUser => _auth.currentUser;

  Stream<AuthState> authStateChanges() => _auth.onAuthStateChange;

  /// Creates an account. [name] is stored in user metadata and copied
  /// into `profiles.name` by the `handle_new_user` database trigger.
  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'name': name.trim()},
    );
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Emails a link that opens the app on the new-password screen.
  Future<void> sendPasswordReset(String email) {
    return _auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: passwordResetRedirect,
    );
  }

  /// Sets a new password for the signed-in (or recovering) user.
  Future<void> updatePassword(String password) {
    return _auth.updateUser(UserAttributes(password: password));
  }

  Future<void> signOut() => _auth.signOut();
}
