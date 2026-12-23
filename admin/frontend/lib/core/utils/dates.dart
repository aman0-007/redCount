import 'package:intl/intl.dart';

String formatDate(DateTime? date) =>
    date == null ? 'N/A' : DateFormat('dd/MM/yyyy').format(date);

/// Firestore holds birth dates as YYYY-MM-DD text.
String formatIsoDate(String iso) => formatDate(DateTime.tryParse(iso));

/// Age in whole years, or null when the birth date is missing.
int? ageOn(String birthDate, DateTime today) {
  final birth = DateTime.tryParse(birthDate);
  if (birth == null) return null;
  final hadBirthday = today.month > birth.month ||
      (today.month == birth.month && today.day >= birth.day);
  return today.year - birth.year - (hadBirthday ? 0 : 1);
}
