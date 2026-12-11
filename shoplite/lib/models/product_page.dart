// Лаборатори 4 — Даалгавар B. Хуудаслалттай (pagination) хариу.
//
// GET /products?limit=20&skip=40 →
// {"products": [{...}, {...}], "total": 194, "skip": 40, "limit": 20}

import 'product.dart';

class ProductPage {
  final List<Product> products;
  final int total;
  final int skip;
  final int limit;

  const ProductPage({
    required this.products,
    required this.total,
    required this.skip,
    required this.limit,
  });

  /// B3. JSON → ProductPage.
  /// - `json['products'] as List`-ийн элемент бүрийг Product.fromJson-оор хөрвүүл
  ///   (collection for: `[for (final item in ...) Product.fromJson(...)]`).
  /// - total, skip, limit байхгүй бол 0.
  factory ProductPage.fromJson(Map<String, dynamic> json) {
    // TODO B3
    return ProductPage(
      products: [
        for (final item in json['products'] as List)
          Product.fromJson(item as Map<String, dynamic>),
      ],
      total: json['total'] as int? ?? 0,
      skip: json['skip'] as int? ?? 0,
      limit: json['limit'] as int? ?? 0,
    );
  }

  /// B4. Дараагийн хуудас байгаа эсэх: skip + ирсэн барааны тоо < total.
  bool get hasMore {
    // TODO B4
    return skip + products.length < total;
  }
}
