import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../core/geo/geo_point.dart';

/// Why the phone's location could not be read.
enum LocationProblem { serviceOff, denied, deniedForever, unavailable }

class LocationException implements Exception {
  const LocationException(this.problem);

  final LocationProblem problem;

  /// A short message for the user.
  String get message => switch (problem) {
    LocationProblem.serviceOff => 'Location is turned off on this phone.',
    LocationProblem.denied => 'Location permission was not given.',
    LocationProblem.deniedForever =>
      'Location is blocked for LifeFlow. You can allow it in Settings.',
    LocationProblem.unavailable => "Couldn't find your location right now.",
  };

  @override
  String toString() => 'LocationException($problem)';
}

/// Reads where the phone is.
abstract class LocationService {
  /// Current position, asking for permission when needed.
  /// Throws a [LocationException] when the location is not available.
  Future<GeoPoint> current();
}

class DeviceLocationService implements LocationService {
  DeviceLocationService({this.maxAge = const Duration(minutes: 5)});

  /// How long a reading is reused before asking the GPS again.
  final Duration maxAge;

  GeoPoint? _cached;
  DateTime? _cachedAt;
  Future<GeoPoint>? _pending;

  @override
  Future<GeoPoint> current() {
    final cachedAt = _cachedAt;
    if (_cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < maxAge) {
      return Future.value(_cached);
    }
    // Several screens may ask at once; share one lookup.
    return _pending ??= _read().whenComplete(() {
      _pending = null;
    });
  }

  Future<GeoPoint> _read() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.serviceOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationProblem.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.deniedForever);
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }
    if (position == null) {
      throw const LocationException(LocationProblem.unavailable);
    }
    final point = GeoPoint(position.latitude, position.longitude);
    _cached = point;
    _cachedAt = DateTime.now();
    return point;
  }
}

final locationServiceProvider = Provider<LocationService>((ref) {
  return DeviceLocationService();
});
