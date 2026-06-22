import 'dart:math' as math;

class RouteEstimate {
  const RouteEstimate({
    required this.distanceKm,
    required this.durationMinutes,
  });

  final double distanceKm;
  final int durationMinutes;

  String get distanceText {
    if (distanceKm < 1) {
      return '${(distanceKm * 1000).round()} m';
    }

    return '${distanceKm.toStringAsFixed(1)} km';
  }

  String get durationText {
    if (durationMinutes < 60) {
      return '$durationMinutes min';
    }

    final int hours = durationMinutes ~/ 60;
    final int minutes = durationMinutes % 60;

    if (minutes == 0) {
      return '$hours h';
    }

    return '$hours h $minutes min';
  }
}

class RouteEstimator {
  RouteEstimator._();

  static const double _earthRadiusKm = 6371;
  static const double _urbanAverageSpeedKmH = 28;

  static RouteEstimate estimate({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
  }) {
    final double distanceKm = _haversineKm(
      originLatitude,
      originLongitude,
      destinationLatitude,
      destinationLongitude,
    );

    final int durationMinutes = math.max(
      1,
      ((distanceKm / _urbanAverageSpeedKmH) * 60).round(),
    );

    return RouteEstimate(
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
    );
  }

  static Uri googleMapsDirectionsUri({
    required String destinationLabel,
    double? destinationLatitude,
    double? destinationLongitude,
  }) {
    final String destination =
        destinationLatitude != null && destinationLongitude != null
        ? '$destinationLatitude,$destinationLongitude'
        : destinationLabel;

    return Uri.https('www.google.com', '/maps/dir/', <String, String>{
      'api': '1',
      'destination': destination,
      'travelmode': 'driving',
    });
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);
    final double startLat = _degreesToRadians(lat1);
    final double endLat = _degreesToRadians(lat2);

    final double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(startLat) *
            math.cos(endLat) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return _earthRadiusKm * c;
  }

  static double _degreesToRadians(double degrees) {
    return degrees * math.pi / 180;
  }
}
