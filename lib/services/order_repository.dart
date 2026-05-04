import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/app_user.dart';
import '../models/order_models.dart';
import 'assignment_engine.dart';

class OrderRepository {
  OrderRepository(this._db, this._engine);

  final FirebaseFirestore _db;
  final AssignmentEngine _engine;
  final _uuid = const Uuid();

  CollectionReference<Map<String, dynamic>> get _orders => _db.collection('orders');

  Stream<List<DeliveryOrder>> watchCustomerOrders(String customerId) {
    return _orders.where('customerId', isEqualTo: customerId).snapshots().map(
          (s) => s.docs.map((d) => DeliveryOrder.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<DeliveryOrder>> watchRestaurantOrders(String restaurantId) {
    return _orders.where('restaurantId', isEqualTo: restaurantId).snapshots().map(
          (s) => s.docs.map((d) => DeliveryOrder.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<DeliveryOrder?> watchOrder(String orderId) {
    return _orders.doc(orderId).snapshots().map(
          (s) => s.exists && s.data() != null ? DeliveryOrder.fromMap(s.id, s.data()!) : null,
        );
  }

  Stream<List<DeliveryOrder>> watchOffersForDriver(String driverId) {
    return _orders.where('offeredDriverId', isEqualTo: driverId).snapshots().map(
          (s) => s.docs.map((d) => DeliveryOrder.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<DeliveryOrder>> watchActiveDeliveryForDriver(String driverId) {
    return _orders.where('driverId', isEqualTo: driverId).snapshots().map(
          (s) => s.docs.map((d) => DeliveryOrder.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<String> placeOrder({
    required String customerId,
    required String restaurantId,
    required List<CartLine> lines,
    required double urgency,
    double? deliveryLat,
    double? deliveryLng,
  }) async {
    final id = _uuid.v4();
    await _orders.doc(id).set({
      'customerId': customerId,
      'restaurantId': restaurantId,
      'lines': lines.map((e) => e.toMap()).toList(),
      'status': 'placed',
      'urgency': urgency,
      'createdAt': FieldValue.serverTimestamp(),
      'assignmentVersion': 0,
      if (deliveryLat != null) 'deliveryLat': deliveryLat,
      if (deliveryLng != null) 'deliveryLng': deliveryLng,
    });
    return id;
  }

  Future<void> confirmOrder(String orderId) async {
    await _orders.doc(orderId).update({
      'status': 'confirmed',
      'confirmedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Computes ranked drivers, persists explainable snapshot, starts first offer.
  Future<void> dispatchAssignment({
    required String orderId,
    required List<AppUser> drivers,
    required double restaurantLat,
    required double restaurantLng,
    required double urgency,
    Duration offerTtl = const Duration(minutes: 2),
  }) async {
    final ranked = _engine.rankWithFallback(
      drivers: drivers,
      restaurantLat: restaurantLat,
      restaurantLng: restaurantLng,
      orderUrgency: urgency,
      useGeohashPrefilter: true,
    );
    if (ranked.isEmpty) {
      await _orders.doc(orderId).update({
        'status': 'awaiting_drivers',
        'assignmentCandidates': [],
        'lastAssignmentNote': 'No eligible drivers with location telemetry.',
      });
      return;
    }
    final candidates = ranked.map((e) => e.toExplainMap()).toList();
    final top = ranked.first;
    final expires = DateTime.now().add(offerTtl);
    await _orders.doc(orderId).update({
      'status': 'driver_offered',
      'assignmentCandidates': candidates,
      'weightsUsed': const AssignmentWeights().toJson(),
      'currentOfferIndex': 0,
      'offeredDriverId': top.driverId,
      'offerExpiresAt': Timestamp.fromDate(expires),
      'lastAssignmentRunAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> advanceOfferAfterDecline(String orderId) async {
    final ref = _orders.doc(orderId);
    await _db.runTransaction((txn) async {
      final snap = await txn.get(ref);
      if (!snap.exists) return;
      final data = snap.data()!;
      final candidates = (data['assignmentCandidates'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      var idx = (data['currentOfferIndex'] as num?)?.toInt() ?? 0;
      idx += 1;
      if (idx >= candidates.length) {
        txn.update(ref, {
          'status': 'awaiting_drivers',
          'offeredDriverId': null,
          'offerExpiresAt': null,
          'assignmentExhaustedAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      final nextId = candidates[idx]['driverId'] as String;
      final expires = DateTime.now().add(const Duration(minutes: 2));
      txn.update(ref, {
        'currentOfferIndex': idx,
        'offeredDriverId': nextId,
        'offerExpiresAt': Timestamp.fromDate(expires),
        'assignmentVersion': FieldValue.increment(1),
      });
    });
  }

  Future<void> markPickedUp(String orderId) async {
    await _orders.doc(orderId).update({
      'status': 'picked_up',
      'pickedUpAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markDelivered({required String orderId, String? proofImageUrl}) async {
    final ref = _orders.doc(orderId);
    await _db.runTransaction((txn) async {
      final snap = await txn.get(ref);
      if (!snap.exists) return;
      final driverId = snap.data()!['driverId'] as String?;
      txn.update(ref, {
        'status': 'delivered',
        'deliveredAt': FieldValue.serverTimestamp(),
        if (proofImageUrl != null) 'proofImageUrl': proofImageUrl,
      });
      if (driverId != null) {
        txn.set(
          _db.collection('users').doc(driverId),
          {
            'driverStatus': 'available',
            'activeOrderId': null,
          },
          SetOptions(merge: true),
        );
      }
    });
  }

  Future<void> submitReview({
    required String orderId,
    required String customerId,
    required int rating,
    required String comment,
  }) async {
    await _db.collection('reviews').add({
      'orderId': orderId,
      'customerId': customerId,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
