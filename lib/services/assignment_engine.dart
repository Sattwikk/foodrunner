import 'dart:math' as math;

import '../models/app_user.dart';
import 'geo_hash.dart';

/// Weighted scoring: distance, order urgency, driver status — with deterministic fallbacks.
class AssignmentWeights {
  const AssignmentWeights({
    this.distance = 0.45,
    this.urgency = 0.35,
    this.status = 0.20,
  });

  final double distance;
  final double urgency;
  final double status;

  double get sum => distance + urgency + status;

  Map<String, dynamic> toJson() => {
        'distance': distance,
        'urgency': urgency,
        'status': status,
      };
}

class DriverScore {
  const DriverScore({
    required this.driverId,
    required this.totalScore,
    required this.distanceKm,
    required this.distanceComponent,
    required this.urgencyComponent,
    required this.statusComponent,
    required this.statusLabel,
    required this.usedFallbackStatus,
    required this.inGeohashPool,
  });

  final String driverId;
  final double totalScore;
  final double distanceKm;
  final double distanceComponent;
  final double urgencyComponent;
  final double statusComponent;
  final String statusLabel;
  final bool usedFallbackStatus;
  final bool inGeohashPool;

  Map<String, dynamic> toExplainMap() {
    return {
      'driverId': driverId,
      'totalScore': totalScore,
      'distanceKm': distanceKm,
      'components': {
        'distance': distanceComponent,
        'urgency': urgencyComponent,
        'status': statusComponent,
      },
      'statusLabel': statusLabel,
      'usedFallbackStatus': usedFallbackStatus,
      'inGeohashPool': inGeohashPool,
    };
  }
}

double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return r * c;
}

double _rad(double d) => d * math.pi / 180.0;

/// Maps shorter distance to higher score in (0,1].
double distanceScore(double km) {
  return 1 / (1 + km);
}

/// `available` > `near_completion` > `busy` (busy only used in fallback wave).
double statusBaseScore(String? status) {
  switch (status) {
    case 'available':
      return 1.0;
    case 'near_completion':
      return 0.72;
    case 'busy':
      return 0.35;
    default:
      return 0.5;
  }
}

List<AppUser> prefilterDriversByGeohash({
  required List<AppUser> drivers,
  required double restaurantLat,
  required double restaurantLng,
  int prefixLen = 4,
  int minPool = 3,
}) {
  final restaurantHash = encodeGeohash(restaurantLat, restaurantLng, precision: 9);
  final prefix = prefixForRestaurantFilter(restaurantHash, prefixLen: prefixLen);
  final inPrefix = drivers.where((d) {
    final p = d.geoHashPrefix;
    if (p == null || p.length < prefixLen) return false;
    return p.substring(0, prefixLen) == prefix;
  }).toList();
  if (inPrefix.length >= minPool) return inPrefix;
  return drivers;
}

class AssignmentEngine {
  AssignmentEngine({this.weights = const AssignmentWeights()});

  final AssignmentWeights weights;

  /// Primary ranking. If [relaxStatus] is true, include `busy` drivers with penalty.
  List<DriverScore> rankDrivers({
    required List<AppUser> drivers,
    required double restaurantLat,
    required double restaurantLng,
    required double orderUrgency,
    bool relaxStatus = false,
    bool useGeohashPrefilter = true,
  }) {
    final pool = useGeohashPrefilter
        ? prefilterDriversByGeohash(
            drivers: drivers,
            restaurantLat: restaurantLat,
            restaurantLng: restaurantLng,
          )
        : drivers;

    final restaurantGeo = encodeGeohash(restaurantLat, restaurantLng, precision: 9);
    final restaurantPrefix = prefixForRestaurantFilter(restaurantGeo);

    final scores = <DriverScore>[];
    for (final d in pool) {
      if (d.lastLat == null || d.lastLng == null) continue;
      final km = haversineKm(d.lastLat!, d.lastLng!, restaurantLat, restaurantLng);
      final distPart = distanceScore(km);
      final urgPart = orderUrgency.clamp(0.0, 1.0);
      var status = d.driverStatus ?? 'available';
      var usedFb = false;
      if (!relaxStatus && status == 'busy') {
        continue;
      }
      if (relaxStatus && status == 'busy') {
        usedFb = true;
      }
      final stPart = statusBaseScore(status);
      final w = weights;
      final inv = w.sum;
      final total = (w.distance * distPart + w.urgency * urgPart + w.status * stPart) / inv;
      final gp = d.geoHashPrefix;
      final inGeo = gp != null &&
          gp.length >= restaurantPrefix.length &&
          gp.substring(0, restaurantPrefix.length) == restaurantPrefix;
      scores.add(DriverScore(
        driverId: d.uid,
        totalScore: total,
        distanceKm: km,
        distanceComponent: distPart,
        urgencyComponent: urgPart,
        statusComponent: stPart,
        statusLabel: status,
        usedFallbackStatus: usedFb,
        inGeohashPool: inGeo,
      ));
    }
    scores.sort((a, b) => b.totalScore.compareTo(a.totalScore));
    return scores;
  }

  /// Deterministic two-wave ranking: primary (non-busy), fallback includes busy with same weights.
  List<DriverScore> rankWithFallback({
    required List<AppUser> drivers,
    required double restaurantLat,
    required double restaurantLng,
    required double orderUrgency,
    bool useGeohashPrefilter = true,
  }) {
    final primary = rankDrivers(
      drivers: drivers,
      restaurantLat: restaurantLat,
      restaurantLng: restaurantLng,
      orderUrgency: orderUrgency,
      relaxStatus: false,
      useGeohashPrefilter: useGeohashPrefilter,
    );
    if (primary.isNotEmpty) return primary;
    return rankDrivers(
      drivers: drivers,
      restaurantLat: restaurantLat,
      restaurantLng: restaurantLng,
      orderUrgency: orderUrgency,
      relaxStatus: true,
      useGeohashPrefilter: false,
    );
  }
}
