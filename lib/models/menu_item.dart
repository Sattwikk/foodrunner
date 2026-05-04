class MenuItem {
  const MenuItem({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.priceCents,
    this.description,
    this.imageUrl,
  });

  final String id;
  final String restaurantId;
  final String name;
  final int priceCents;
  final String? description;
  final String? imageUrl;

  factory MenuItem.fromMap(String id, Map<String, dynamic> m) {
    return MenuItem(
      id: id,
      restaurantId: m['restaurantId'] as String? ?? '',
      name: m['name'] as String? ?? 'Item',
      priceCents: (m['priceCents'] as num?)?.toInt() ?? 0,
      description: m['description'] as String?,
      imageUrl: m['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'restaurantId': restaurantId,
      'name': name,
      'priceCents': priceCents,
      if (description != null) 'description': description,
      if (imageUrl != null) 'imageUrl': imageUrl,
    };
  }
}
