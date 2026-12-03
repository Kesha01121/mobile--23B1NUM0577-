// Лаборатори 3 · Даалгавар B — FavoritesProvider.
// Product-ийг бүтнээр нь хадгална — ингэснээр жагсаалтыг сүлжээгүйгээр
// харуулж, 5-р лабд toJson()-оор локал хадгална.

import 'package:flutter/foundation.dart';

import '../models/product.dart';

class FavoritesProvider extends ChangeNotifier {
  // productId → Product
  final Map<int, Product> _items = {};

  /// Гаднаас өөрчлөх боломжгүй жагсаалт.
  List<Product> get items => List.unmodifiable(_items.values);
  int get count => _items.length;

  /// B6. Дуртай бараа мөн эсэх.
  bool isFavorite(int productId) {
    // TODO B6
    return _items.containsKey(productId);
  }

  /// B7. Байвал хасна, байхгүй бол нэмнэ. Аль ч тохиолдолд мэдэгдэнэ.
  /// Зөвлөмж: Map.remove() устгасан утгыг (эсвэл null) буцаадаг.
  void toggle(Product product) {
    // TODO B7
    if (_items.remove(product.id) == null){
      _items[product.id] = product;
    }
    notifyListeners();
  }
}
