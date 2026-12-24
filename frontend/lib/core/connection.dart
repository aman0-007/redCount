import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the phone has mobile data or Wi-Fi.
class Connection {
  Stream<bool> get isOnline => Connectivity().onConnectivityChanged.map(
    (all) => all.any((item) => item != ConnectivityResult.none),
  );
}
