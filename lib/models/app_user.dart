import 'user_role.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.fcmToken,
    this.lastLat,
    this.lastLng,
    this.geoHashPrefix,
    this.driverStatus,
    this.activeOrderId,
  });

  final String uid;
  final String email;
  final String displayName;
  final UserRole role;
  final String? fcmToken;
  final double? lastLat;
  final double? lastLng;
  final String? geoHashPrefix;
  final String? driverStatus;
  final String? activeOrderId;

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) {
    return AppUser(
      uid: uid,
      email: m['email'] as String? ?? '',
      displayName: m['displayName'] as String? ?? '',
      role: UserRole.fromString(m['role'] as String?) ?? UserRole.customer,
      fcmToken: m['fcmToken'] as String?,
      lastLat: (m['lastLat'] as num?)?.toDouble(),
      lastLng: (m['lastLng'] as num?)?.toDouble(),
      geoHashPrefix: m['geoHashPrefix'] as String?,
      driverStatus: m['driverStatus'] as String?,
      activeOrderId: m['activeOrderId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'role': role.firestoreValue,
      if (fcmToken != null) 'fcmToken': fcmToken,
      if (lastLat != null) 'lastLat': lastLat,
      if (lastLng != null) 'lastLng': lastLng,
      if (geoHashPrefix != null) 'geoHashPrefix': geoHashPrefix,
      if (driverStatus != null) 'driverStatus': driverStatus,
      if (activeOrderId != null) 'activeOrderId': activeOrderId,
    };
  }
}
