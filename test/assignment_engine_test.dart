import 'package:flutter_test/flutter_test.dart';
import 'package:project_2/models/app_user.dart';
import 'package:project_2/models/user_role.dart';
import 'package:project_2/services/assignment_engine.dart';
import 'package:project_2/services/geo_hash.dart';

AppUser driver({
  required String id,
  double? lat,
  double? lng,
  String status = 'available',
  String? geoPrefix,
}) {
  return AppUser(
    uid: id,
    email: '$id@test.dev',
    displayName: id,
    role: UserRole.driver,
    lastLat: lat,
    lastLng: lng,
    driverStatus: status,
    geoHashPrefix: geoPrefix ?? (lat != null && lng != null ? prefixForRestaurantFilter(encodeGeohash(lat, lng)) : null),
  );
}

void main() {
  test('closer driver ranks higher with same status and urgency', () {
    final engine = AssignmentEngine();
    final drivers = [
      driver(id: 'far', lat: 33.80, lng: -84.50, geoPrefix: 'dn'),
      driver(id: 'near', lat: 33.751, lng: -84.389, geoPrefix: 'dn'),
    ];
    final ranked = engine.rankWithFallback(
      drivers: drivers,
      restaurantLat: 33.749,
      restaurantLng: -84.388,
      orderUrgency: 0.5,
      useGeohashPrefilter: false,
    );
    expect(ranked.first.driverId, 'near');
  });

  test('fallback wave includes busy drivers when primary pool empty', () {
    final engine = AssignmentEngine();
    final drivers = [
      driver(id: 'busy_only', lat: 33.75, lng: -84.39, status: 'busy'),
    ];
    final ranked = engine.rankWithFallback(
      drivers: drivers,
      restaurantLat: 33.749,
      restaurantLng: -84.388,
      orderUrgency: 0.8,
      useGeohashPrefilter: false,
    );
    expect(ranked, isNotEmpty);
    expect(ranked.first.usedFallbackStatus, isTrue);
  });
}
