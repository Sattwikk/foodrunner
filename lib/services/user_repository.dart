import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import 'geo_hash.dart';

class UserRepository {
  UserRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  Future<void> upsertProfile({
    required String uid,
    required String email,
    required String displayName,
    required UserRole role,
  }) {
    return _users.doc(uid).set({
      'email': email,
      'displayName': displayName,
      'role': role.firestoreValue,
      if (role == UserRole.driver) 'driverStatus': 'available',
    }, SetOptions(merge: true));
  }

  Future<AppUser?> getUser(String uid) async {
    final s = await _users.doc(uid).get();
    if (!s.exists) return null;
    return AppUser.fromMap(uid, s.data()!);
  }

  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((s) {
      if (!s.exists || s.data() == null) return null;
      return AppUser.fromMap(uid, s.data()!);
    });
  }

  Future<void> saveFcmToken(String uid, String token) {
    return _users.doc(uid).set({'fcmToken': token}, SetOptions(merge: true));
  }

  Future<void> updateDriverTelemetry({
    required String uid,
    required double lat,
    required double lng,
    required String driverStatus,
  }) {
    final gh = prefixForRestaurantFilter(encodeGeohash(lat, lng, precision: 9), prefixLen: 4);
    return _users.doc(uid).set({
      'lastLat': lat,
      'lastLng': lng,
      'geoHashPrefix': gh,
      'driverStatus': driverStatus,
    }, SetOptions(merge: true));
  }

  Future<void> setDriverStatus(String uid, String status) {
    return _users.doc(uid).set({'driverStatus': status}, SetOptions(merge: true));
  }

  Stream<List<AppUser>> watchDrivers() {
    return _users.where('role', isEqualTo: UserRole.driver.firestoreValue).snapshots().map(
          (s) => s.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<List<AppUser>> fetchDriversOnce() async {
    final s = await _users.where('role', isEqualTo: UserRole.driver.firestoreValue).get();
    return s.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList();
  }
}
