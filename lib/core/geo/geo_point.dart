import 'dart:math' as math;

/// A latitude/longitude pair in degrees.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  /// Straight-line distance in metres (haversine).
  double distanceTo(GeoPoint other) {
    const earthRadius = 6371000.0;
    final dLat = _rad(other.lat - lat);
    final dLng = _rad(other.lng - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat)) *
            math.cos(_rad(other.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadius * math.asin(math.sqrt(a));
  }

  /// Rounded copy, used as a cache key (3 decimals is about 100 m).
  GeoPoint rounded([int decimals = 3]) {
    final f = math.pow(10, decimals);
    return GeoPoint((lat * f).round() / f, (lng * f).round() / f);
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

double _rad(double deg) => deg * math.pi / 180;
