// Лаборатори 4 — Даалгавар C. Барааны өгөгдлийн цорын ганц эх сурвалж (Repository pattern).
// UI, provider-ууд http, URL, JSON-ийн талаар юу ч мэдэхгүй — зөвхөн эдгээр аргыг дуудна.

// ignore_for_file: unused_field

import '../models/product.dart';
import '../models/product_page.dart';
import 'api_client.dart';

class ProductRepository {
  ProductRepository(this._api);

  final ApiClient _api;

  /// C2. GET /products?limit=&skip=
  ///     [category] өгөгдвөл GET /products/category/{category}?limit=&skip=
  /// Жишээ: `final json = await _api.get(path, query: {'limit': limit, 'skip': skip});`
  Future<ProductPage> fetchProducts({int limit = 20, int skip = 0, String? category}) async {
    // TODO C2
    final path = category == null ? '/products' : '/products/category/$category';
    final json = await _api.get(path, query: {'limit': limit, 'skip': skip});
    return ProductPage.fromJson(json as Map<String, dynamic>);
  }

  /// C3. GET /products/search?q=&limit=&skip=
  Future<ProductPage> search(String query, {int limit = 20, int skip = 0}) async {
    // TODO C3
    final json = await _api.get('/products/search', query: {'q': query, 'limit': limit, 'skip': skip});
    return ProductPage.fromJson(json as Map<String, dynamic>);
  }

  /// C4. GET /products/category-list → ["beauty", "fragrances", ...]
  /// Хариу нь Map биш List! `(json as List).cast<String>()`
  Future<List<String>> fetchCategories() async {
    // TODO C4
    final json = await _api.get('/products/category-list');
    return (json as List).cast<String>();
  }

  /// C5. GET /products/{id}. Байхгүй бол ApiClient ApiException(statusCode: 404) шиднэ.
  Future<Product> fetchProduct(int id) async {
    // TODO C5
    final json = await _api.get('/products/$id');
    return Product.fromJson(json as Map<String, dynamic>);
  }
}
