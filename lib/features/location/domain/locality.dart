import 'dart:math';

enum Locality {
  gachibowli('Gachibowli', 17.440, 78.349),
  madhapur('Madhapur', 17.448, 78.391);

  const Locality(this.label, this.latitude, this.longitude);
  final String label;
  final double latitude;
  final double longitude;

  bool matches(String input) =>
      '$label, Hyderabad'.toLowerCase().contains(input.trim().toLowerCase());

  // These are approximate area centres, never residential or meeting points.
  double _distance(double lat, double lon) {
    const rad = pi / 180;
    final a =
        pow(sin((lat - latitude) * rad / 2), 2) +
        cos(lat * rad) *
            cos(latitude * rad) *
            pow(sin((lon - longitude) * rad / 2), 2);
    return 12742000 * asin(sqrt(a.clamp(0, 1)));
  }

  static Locality? suggest(double lat, double lon, double accuracy) {
    if (!accuracy.isFinite ||
        accuracy < 0 ||
        accuracy > 1000 ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180) {
      return null;
    }
    Locality? nearest;
    var distance = 3000.0;
    for (final area in values) {
      final metres = area._distance(lat, lon);
      if (metres <= distance) {
        nearest = area;
        distance = metres;
      }
    }
    return nearest;
  }
}

enum LocationIssue implements Exception { denied, unavailable, outside }

abstract interface class AreaLocator {
  Future<Locality> suggest();
}
