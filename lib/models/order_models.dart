class CartLine {
  const CartLine({
    required this.menuItemId,
    required this.name,
    required this.priceCents,
    this.qty = 1,
  });

  final String menuItemId;
  final String name;
  final int priceCents;
  final int qty;

  int get lineTotal => priceCents * qty;

  Map<String, dynamic> toMap() => {
        'menuItemId': menuItemId,
        'name': name,
        'priceCents': priceCents,
        'qty': qty,
      };

  static CartLine fromMap(Map<String, dynamic> m) {
    return CartLine(
      menuItemId: m['menuItemId'] as String? ?? '',
      name: m['name'] as String? ?? '',
      priceCents: (m['priceCents'] as num?)?.toInt() ?? 0,
      qty: (m['qty'] as num?)?.toInt() ?? 1,
    );
  }
}

DateTime readFirestoreTime(dynamic v) {
  if (v is DateTime) return v;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  try {
    final seconds = (v as dynamic).seconds as int;
    final nanoseconds = ((v as dynamic).nanoseconds as int?) ?? 0;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000 + nanoseconds ~/ 1000000);
  } catch (_) {
    return DateTime.now();
  }
}

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.lines,
    required this.status,
    required this.urgency,
    required this.createdAt,
    this.driverId,
    this.deliveryLat,
    this.deliveryLng,
    this.offeredDriverId,
    this.offerExpiresAt,
    this.currentOfferIndex,
    this.assignmentCandidates,
    this.assignmentVersion,
    this.proofImageUrl,
  });

  final String id;
  final String customerId;
  final String restaurantId;
  final List<CartLine> lines;
  final String status;
  final double urgency;
  final DateTime createdAt;
  final String? driverId;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? offeredDriverId;
  final DateTime? offerExpiresAt;
  final int? currentOfferIndex;
  final List<Map<String, dynamic>>? assignmentCandidates;
  final int? assignmentVersion;
  final String? proofImageUrl;

  int get subtotalCents => lines.fold(0, (s, l) => s + l.lineTotal);

  factory DeliveryOrder.fromMap(String id, Map<String, dynamic> m) {
    final rawLines = m['lines'] as List<dynamic>? ?? [];
    return DeliveryOrder(
      id: id,
      customerId: m['customerId'] as String? ?? '',
      restaurantId: m['restaurantId'] as String? ?? '',
      lines: rawLines.map((e) => CartLine.fromMap(Map<String, dynamic>.from(e as Map))).toList(),
      status: m['status'] as String? ?? 'placed',
      urgency: (m['urgency'] as num?)?.toDouble() ?? 0.5,
      createdAt: readFirestoreTime(m['createdAt']),
      driverId: m['driverId'] as String?,
      deliveryLat: (m['deliveryLat'] as num?)?.toDouble(),
      deliveryLng: (m['deliveryLng'] as num?)?.toDouble(),
      offeredDriverId: m['offeredDriverId'] as String?,
      offerExpiresAt: m['offerExpiresAt'] != null ? readFirestoreTime(m['offerExpiresAt']) : null,
      currentOfferIndex: (m['currentOfferIndex'] as num?)?.toInt(),
      assignmentCandidates: (m['assignmentCandidates'] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      assignmentVersion: (m['assignmentVersion'] as num?)?.toInt(),
      proofImageUrl: m['proofImageUrl'] as String?,
    );
  }
}
