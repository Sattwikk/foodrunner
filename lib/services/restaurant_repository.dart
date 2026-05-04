import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/menu_item.dart';
import '../models/restaurant.dart';

class RestaurantRepository {
  RestaurantRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _restaurants => _db.collection('restaurants');
  CollectionReference<Map<String, dynamic>> get _menu => _db.collection('menu_items');

  Stream<List<Restaurant>> watchAllRestaurants() {
    return _restaurants.where('isOpen', isEqualTo: true).snapshots().map(
          (s) => s.docs.map((d) => Restaurant.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<Restaurant>> watchMyRestaurants(String ownerUid) {
    return _restaurants.where('ownerUid', isEqualTo: ownerUid).snapshots().map(
          (s) => s.docs.map((d) => Restaurant.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<Restaurant?> watchRestaurant(String id) {
    return _restaurants.doc(id).snapshots().map(
          (s) => s.exists && s.data() != null ? Restaurant.fromMap(s.id, s.data()!) : null,
        );
  }

  Future<String> createRestaurant(Restaurant r) async {
    final doc = _restaurants.doc();
    await doc.set(r.toMap());
    return doc.id;
  }

  Stream<List<MenuItem>> watchMenu(String restaurantId) {
    return _menu.where('restaurantId', isEqualTo: restaurantId).snapshots().map(
          (s) => s.docs.map((d) => MenuItem.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<String> addMenuItem(MenuItem item) async {
    final doc = _menu.doc();
    await doc.set(item.toMap());
    return doc.id;
  }

  Future<void> updateMenuItemImage(String itemId, String imageUrl) {
    return _menu.doc(itemId).update({'imageUrl': imageUrl});
  }
}
