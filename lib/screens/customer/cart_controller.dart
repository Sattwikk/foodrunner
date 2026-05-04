import 'package:flutter/foundation.dart';

import '../../models/menu_item.dart';

class LineQty {
  const LineQty({required this.item, required this.qty});

  final MenuItem item;
  final int qty;
}

class CartController extends ChangeNotifier {
  final Map<String, LineQty> _lines = {};

  List<LineQty> get lines => _lines.values.toList();

  int quantityFor(String menuItemId) => _lines[menuItemId]?.qty ?? 0;

  void add(MenuItem item) {
    final existing = _lines[item.id];
    if (existing == null) {
      _lines[item.id] = LineQty(item: item, qty: 1);
    } else {
      _lines[item.id] = LineQty(item: item, qty: existing.qty + 1);
    }
    notifyListeners();
  }

  void removeOne(String menuItemId) {
    final existing = _lines[menuItemId];
    if (existing == null) return;
    if (existing.qty <= 1) {
      _lines.remove(menuItemId);
    } else {
      _lines[menuItemId] = LineQty(item: existing.item, qty: existing.qty - 1);
    }
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  int get subtotalCents => lines.fold(0, (s, l) => s + l.item.priceCents * l.qty);
}
