import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../backend/app_exception.dart';
import '../location/geo_location.dart';

/// Opens the phone app with [number] filled in. The user presses call.
Future<void> callNumber(String number) =>
    _open(Uri(scheme: 'tel', path: number.replaceAll(' ', '')));

Future<void> writeEmail(String address) =>
    _open(Uri(scheme: 'mailto', path: address));

/// Opens the way to [place] in Google Maps, or in the browser without it.
Future<void> openDirections(GeoLocation place) => _open(
  Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '${place.latitude},${place.longitude}',
  }),
);

Future<void> _open(Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } on PlatformException {
    // Told below.
  }
  throw const AppException('This phone has no app that can open this.');
}
