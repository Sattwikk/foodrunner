import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'user_repository.dart';

/// Registers FCM token on the user profile for operational messaging (server/Console).
class MessagingService {
  MessagingService(this._messaging, this._users);

  final FirebaseMessaging _messaging;
  final UserRepository _users;
  String? _lastBoundUid;

  Future<void> initForSignedInUser(String uid) async {
    if (_lastBoundUid == uid) return;
    _lastBoundUid = uid;
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (kDebugMode) {
        debugPrint('FCM permission: ${settings.authorizationStatus}');
      }
      final token = await _messaging.getToken();
      if (token != null) {
        await _users.saveFcmToken(uid, token);
      }
      FirebaseMessaging.instance.onTokenRefresh.listen((t) {
        _users.saveFcmToken(uid, t);
      });
    } catch (e, st) {
      debugPrint('MessagingService init failed: $e\n$st');
    }
  }

  void clearBinding() {
    _lastBoundUid = null;
  }
}
