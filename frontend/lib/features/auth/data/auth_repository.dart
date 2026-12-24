import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/backend/app_exception.dart';

class AuthRepository {
  AuthRepository(this._auth, this._google);

  final FirebaseAuth _auth;
  final GoogleSignIn _google;

  /// Emits the user id, or null when signed out.
  late final Stream<String?> userIds = _auth.authStateChanges().map(
    (user) => user?.uid,
  );

  /// [userId] and [email] are only available after sign-in.
  String get userId => _auth.currentUser!.uid;
  String get email => _auth.currentUser!.email ?? '';

  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  Future<void> signUp(String email, String password) => _guard(
    () => _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  /// Returns false when the user closes the Google window.
  Future<bool> signInWithGoogle() async {
    final credential = await _googleCredential();
    if (credential == null) return false;
    await _guard(() => _auth.signInWithCredential(credential));
    return true;
  }

  late final Future<void> _googleReady = _google.initialize();

  /// Null when the user closes the Google window.
  Future<AuthCredential?> _googleCredential() async {
    try {
      await _googleReady;
      final account = await _google.authenticate();
      return GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      debugPrint('Google sign-in failed: $error');
      throw const AppException('Could not sign in with Google. Try again.');
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> sendVerificationEmail() =>
      _guard(() => _auth.currentUser!.sendEmailVerification());

  /// As far as this phone knows. See [checkEmailVerified].
  bool get isEmailVerified => _auth.currentUser!.emailVerified;

  /// False for accounts that only sign in with Google.
  bool get hasPassword => _auth.currentUser!.providerData.any(
    (provider) => provider.providerId == EmailAuthProvider.PROVIDER_ID,
  );

  /// Proves again who is using the phone, with the [password] or with Google.
  /// Returns false when the user closes the Google window.
  Future<bool> reauthenticate({String? password}) async {
    final credential = password == null
        ? await _googleCredential()
        : EmailAuthProvider.credential(email: email, password: password);
    if (credential == null) return false;
    await _guard(
      () => _auth.currentUser!.reauthenticateWithCredential(credential),
    );
    return true;
  }

  /// Removes the sign-in itself. Call [reauthenticate] first.
  Future<void> deleteUser() async {
    await _guard(() => _auth.currentUser!.delete());
    await _googleReady;
    await _google.signOut();
  }

  /// Asks the server, because the link is opened outside the app.
  Future<bool> checkEmailVerified() async {
    await _guard(() => _auth.currentUser!.reload());
    final user = _auth.currentUser!;
    if (!user.emailVerified) return false;
    // The security rules read this from the token, which may be older.
    await _guard(() => user.getIdToken(true));
    return true;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    // Lets the user choose another Google account next time.
    await _googleReady;
    await _google.signOut();
  }

  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw AppException(_messageFor(error.code));
    }
  }

  static String _messageFor(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'This email already has an account. Try signing in.';
      case 'user-mismatch':
        return 'Choose the Google account you are signed in with.';
      case 'account-exists-with-different-credential':
        return 'This email uses another sign-in method.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      default:
        return 'Could not sign in. Please try again.';
    }
  }
}
