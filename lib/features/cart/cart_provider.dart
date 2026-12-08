import 'package:flutter/foundation.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/core/models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final Map<String, int> _quantities = {};
  String? _userId;

  List<CartItem> get items => _quantities.entries
      .map((entry) => CartItem(productId: entry.key, quantity: entry.value))
      .toList(growable: false);

  Map<String, int> get quantities => Map.unmodifiable(_quantities);

  int get distinctProductCount => _quantities.length;

  void bindToUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    clear();
  }

  bool add(String productId) => addQuantity(productId, 1);

  bool addQuantity(String productId, int quantity) {
    if (productId.isEmpty || quantity <= 0) return false;
    if (!_quantities.containsKey(productId) &&
        _quantities.length >= AppConstants.maxDistinctProducts) {
      return false;
    }
    _quantities.update(
      productId,
      (current) => current + quantity,
      ifAbsent: () => quantity,
    );
    notifyListeners();
    return true;
  }

  void setQuantity(String productId, int quantity) {
    if (!_quantities.containsKey(productId)) return;
    if (quantity <= 0) {
      _quantities.remove(productId);
    } else {
      _quantities[productId] = quantity;
    }
    notifyListeners();
  }

  void remove(String productId) {
    if (_quantities.remove(productId) != null) notifyListeners();
  }

  void clear() {
    if (_quantities.isEmpty) return;
    _quantities.clear();
    notifyListeners();
  }
}
