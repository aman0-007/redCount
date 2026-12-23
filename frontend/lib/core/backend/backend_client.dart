import 'package:cloud_functions/cloud_functions.dart';

import 'app_exception.dart';

/// Calls the Cloud Functions in `backend/`. Every write goes through here:
/// Firestore rules do not let the app change data directly.
class BackendClient {
  BackendClient(this._functions);

  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> data = const {},
  ]) async {
    try {
      final result = await _functions.httpsCallable(name).call<Object?>(data);
      final value = result.data;
      return value is Map ? Map<String, dynamic>.from(value) : const {};
    } on FirebaseFunctionsException catch (error) {
      throw AppException(_messageFor(error));
    }
  }

  static String _messageFor(FirebaseFunctionsException error) {
    switch (error.code) {
      case 'unavailable':
      case 'deadline-exceeded':
        return 'No connection. Check your internet and try again.';
      case 'internal':
      case 'unknown':
        return 'Something went wrong. Please try again.';
      default:
        return error.message ?? 'Something went wrong. Please try again.';
    }
  }
}
