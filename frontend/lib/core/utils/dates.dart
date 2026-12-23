import 'package:intl/intl.dart';

/// The backend stores calendar dates (birth date, needed-by date) as
/// YYYY-MM-DD text, so they never shift between time zones.
String toIsoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

String formatDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('dd/MM/yyyy, h:mm a').format(date);

String formatIsoDate(String iso) {
  final date = DateTime.tryParse(iso);
  return date == null ? iso : formatDate(date);
}
