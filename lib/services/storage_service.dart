import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  StorageService(this._storage);

  final FirebaseStorage _storage;

  Future<String> uploadMenuImage({
    required String restaurantId,
    required String menuItemId,
    required File file,
  }) async {
    final ref = _storage.ref().child('restaurants/$restaurantId/menu/$menuItemId.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<String> uploadDeliveryProof({
    required String orderId,
    required File file,
  }) async {
    final ref = _storage.ref().child('orders/$orderId/delivery_proof.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }
}
