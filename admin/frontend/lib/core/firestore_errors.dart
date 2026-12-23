import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_exception.dart';

/// Turns Firestore errors into messages for the user.
Future<T> withUserMessages<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (error) {
    throw AppException(switch (error.code) {
      'unavailable' ||
      'deadline-exceeded' =>
        'No connection. Check your internet and try again.',
      'permission-denied' => 'Your account does not have admin access.',
      'resource-exhausted' =>
        'Firebase has reached its daily limit. Please try again tomorrow.',
      _ => 'Something went wrong. Please try again.',
    });
  }
}
