String? requiredText(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

String? validatePhone(String? value) =>
    RegExp(r'^\+?[0-9][0-9 -]{6,16}$').hasMatch(value?.trim() ?? '')
        ? null
        : 'Enter a valid phone number';

/// New accounts are limited to these email providers.
String? validateNewEmail(String? value) =>
    RegExp(r'^[a-zA-Z0-9._%+-]+@(gmail\.com|outlook\.com|ves\.ac\.in)$')
            .hasMatch(value?.trim() ?? '')
        ? null
        : 'Use a Gmail, Outlook or VES email address';

String? validateEmail(String? value) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '')
        ? null
        : 'Enter a valid email address';

String? validateNewPassword(String? value) =>
    RegExp(r'^(?=.*[A-Z])(?=.*[a-z])(?=.*[0-9])(?=.*[!@#$&*]).{8,}$')
            .hasMatch(value ?? '')
        ? null
        : 'Use 8+ characters with upper and lower case, a number '
            r'and one of !@#$&*';
