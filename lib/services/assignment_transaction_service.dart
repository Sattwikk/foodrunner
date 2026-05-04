import 'package:cloud_firestore/cloud_firestore.dart';

/// Graduate extension: atomic accept to prevent double assignment under concurrent taps.
class AssignmentTransactionService {
  AssignmentTransactionService(this._db);

  final FirebaseFirestore _db;

  Future<void> acceptOffer({
    required String orderId,
    required String driverId,
  }) async {
    final orderRef = _db.collection('orders').doc(orderId);
    final driverRef = _db.collection('users').doc(driverId);

    await _db.runTransaction((txn) async {
      final snap = await txn.get(orderRef);
      if (!snap.exists) {
        throw StateError('Order not found');
      }
      final data = snap.data()!;
      if (data['offeredDriverId'] != driverId) {
        throw StateError('This offer is no longer assigned to you.');
      }
      if (data['status'] != 'driver_offered') {
        throw StateError('Order is not awaiting driver acceptance.');
      }

      txn.update(orderRef, {
        'status': 'assigned',
        'driverId': driverId,
        'offeredDriverId': null,
        'offerExpiresAt': null,
        'acceptedAt': FieldValue.serverTimestamp(),
        'assignmentVersion': FieldValue.increment(1),
      });

      txn.set(
        driverRef,
        {
          'driverStatus': 'busy',
          'activeOrderId': orderId,
        },
        SetOptions(merge: true),
      );
    });
  }
}
