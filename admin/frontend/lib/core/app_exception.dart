/// An error whose [message] is written for the user.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Text to show for any error, without leaking technical details.
String userMessage(Object error) => error is AppException
    ? error.message
    : 'Something went wrong. Please try again.';
