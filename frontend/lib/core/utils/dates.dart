import 'package:intl/intl.dart';

/// Firestore holds calendar dates (birth date, needed-by date) as
/// YYYY-MM-DD text, so they never shift between time zones.
String toIsoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

String formatDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('dd/MM/yyyy, h:mm a').format(date);

/// Age in whole years, or null when the birth date is missing.
int? ageOn(String birthDate, DateTime today) {
  final birth = DateTime.tryParse(birthDate);
  if (birth == null) return null;
  final hadBirthday =
      today.month > birth.month ||
      (today.month == birth.month && today.day >= birth.day);
  return today.year - birth.year - (hadBirthday ? 0 : 1);
}

String formatIsoDate(String iso) {
  final date = DateTime.tryParse(iso);
  return date == null ? iso : formatDate(date);
}
