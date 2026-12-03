// Лаборатори 3 · Даалгавар B — CartProvider.
// Лаб 1-ийн Cart логикийг UI-д холбох ChangeNotifier. Өгөгдөл өөрчлөгдөх бүрт
// notifyListeners() дуудаж, сонсож буй виджетүүдийг дахин build хийлгэнэ.

import 'package:flutter/foundation.dart';

import '../models/cart.dart';
import '../models/product.dart';

class CartProvider extends ChangeNotifier {
  CartProvider([Cart? cart]) : _cart = cart ?? Cart();

  final Cart _cart;

  // Унших getter-ууд бэлэн — Cart-д шууд дамжуулна.
  List<CartItem> get items => _cart.items;
  bool get isEmpty => _cart.isEmpty;
  int get totalQuantity => _cart.totalQuantity;
  double get totalPrice => _cart.totalPrice;

  /// B1. Сагсанд байгаа тухайн барааны тоо (байхгүй бол 0).
  int quantityOf(int productId) {
    // TODO B1: items дотроос product.id == productId мөрийг олж quantity-г буцаа
    for (final item in items) {
      if(item.product.id == productId){
        return item.quantity;
      }
    }
    return 0;
  }

  /// B2. Бараа нэмэх. Нөөцөөс хэтэрвэл Cart.add нь OutOfStockException шиднэ —
  /// тэр үед сагс өөрчлөгдөхгүй тул notifyListeners() дуудагдах ЁСГҮЙ.
  void add(Product product, {int quantity = 1}) {
    // TODO B2: _cart.add(...) дуудаад, дараа нь notifyListeners()
    _cart.add(product, quantity: quantity);
    notifyListeners();
  }

  /// B3. Тоог 1-ээр хасах (0 болвол мөр устна — Cart.decrease үүнийг хийдэг).
  void decrease(int productId) {
    // TODO B3
    _cart.decrease(productId);
    notifyListeners();
  }

  /// B4. Мөрийг бүхэлд нь устгах.
  void remove(int productId) {
    // TODO B4
    _cart.remove(productId);
    notifyListeners();
  }

  /// B5. Сагс хоослох.
  void clear() {
    // TODO B5
    _cart.clear();
    notifyListeners();
  }
}
