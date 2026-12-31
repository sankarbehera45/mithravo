import 'package:geolocator/geolocator.dart';

import '../domain/locality.dart';

class ForegroundLocator implements AreaLocator {
  const ForegroundLocator();

  @override
  Future<Locality> suggest() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw LocationIssue.unavailable;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw LocationIssue.denied;
      }
      final fix = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (fix.accuracy > 1000 ||
          DateTime.now().difference(fix.timestamp).abs() >
              const Duration(minutes: 2)) {
        throw LocationIssue.unavailable;
      }
      return Locality.suggest(fix.latitude, fix.longitude, fix.accuracy) ??
          (throw LocationIssue.outside);
    } on LocationIssue {
      rethrow;
    } on Exception {
      throw LocationIssue.unavailable;
    }
  }
}
