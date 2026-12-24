import 'package:url_launcher/url_launcher.dart';

/// Opens the phone app with [number] filled in. The user presses call.
Future<void> callNumber(String number) =>
    launchUrl(Uri(scheme: 'tel', path: number.replaceAll(' ', '')));
