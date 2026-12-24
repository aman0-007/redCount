import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_exception.dart';

/// Runs all writes of one user action: either every write is saved, or none.
///
/// This uses a transaction even when nothing is read first. Other writes wait
/// silently while the phone is offline; a transaction fails, so the user knows.
Future<void> firestoreWrite(
  FirebaseFirestore db,
  Future<void> Function(Transaction transaction) action,
) async {
  // Firestore may replace an error thrown inside a transaction with its own,
  // so ours is kept here.
  AppException? refused;
  try {
    await withUserMessages(
      () => db.runTransaction((transaction) async {
        refused = null;
        try {
          await action(transaction);
        } on AppException catch (error) {
          refused = error;
          rethrow;
        }
      }, timeout: const Duration(seconds: 15)),
    );
  } catch (_) {
    if (refused != null) throw refused!;
    rethrow;
  }
}

/// Turns Firestore errors into messages for the user.
Future<T> withUserMessages<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (error) {
    throw AppException(_messageFor(error.code));
  }
}

String _messageFor(String code) {
  switch (code) {
    case 'unavailable':
    case 'deadline-exceeded':
      return 'No connection. Check your internet and try again.';
    case 'permission-denied':
      return 'This is not possible right now. Check the details, or reload the '
          'page in case something has changed.';
    case 'resource-exhausted':
      return 'The app has reached its daily limit. Please try again tomorrow.';
    default:
      return 'Something went wrong. Please try again.';
  }
}
