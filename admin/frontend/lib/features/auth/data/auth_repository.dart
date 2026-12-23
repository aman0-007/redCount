import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/app_exception.dart';
import '../../../core/firestore_errors.dart';

enum AdminAccess { granted, denied, emailNotVerified }

class AuthRepository {
  AuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Emits the user id, or null when signed out.
  late final Stream<String?> userIds =
      _auth.authStateChanges().map((user) => user?.uid);

  Future<void> signIn(String email, String password) => _guard(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  Future<void> signOut() => _auth.signOut();

  /// Also how new admins choose their first password.
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> sendVerificationEmail() =>
      _guard(() => _auth.currentUser!.sendEmailVerification());

  Future<AdminAccess> checkAccess() async {
    await _guard(() => _auth.currentUser!.reload());
    final user = _auth.currentUser!;
    final admin = await withUserMessages(
      () => _db
          .collection('admins')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server)),
    );
    if (!admin.exists) return AdminAccess.denied;
    if (!user.emailVerified) return AdminAccess.emailNotVerified;
    // The security rules read this from the token, which may be older.
    await _guard(() => user.getIdToken(true));
    return AdminAccess.granted;
  }

  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw AppException(switch (error.code) {
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' =>
          'Wrong email or password.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' => 'Too many attempts. Please wait and try again.',
        'network-request-failed' =>
          'No connection. Check your internet and try again.',
        _ => 'Something went wrong. Please try again.',
      });
    }
  }
}
