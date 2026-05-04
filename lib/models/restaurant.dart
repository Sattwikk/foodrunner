class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.lat,
    required this.lng,
    this.imageUrl,
    this.isOpen = true,
  });

  final String id;
  final String name;
  final String ownerUid;
  final double lat;
  final double lng;
  final String? imageUrl;
  final bool isOpen;

  factory Restaurant.fromMap(String id, Map<String, dynamic> m) {
    return Restaurant(
      id: id,
      name: m['name'] as String? ?? 'Restaurant',
      ownerUid: m['ownerUid'] as String? ?? '',
      lat: (m['lat'] as num?)?.toDouble() ?? 0,
      lng: (m['lng'] as num?)?.toDouble() ?? 0,
      imageUrl: m['imageUrl'] as String?,
      isOpen: m['isOpen'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ownerUid': ownerUid,
      'lat': lat,
      'lng': lng,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'isOpen': isOpen,
    };
  }
}
