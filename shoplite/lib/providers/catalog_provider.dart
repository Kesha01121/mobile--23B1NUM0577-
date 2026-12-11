// Лаборатори 4 — Даалгавар D. Талбар, getter, loadInitial бэлэн; D1–D5-ыг бичнэ.

// ignore_for_file: unused_field, unused_element, unused_import, prefer_final_fields
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/product_repository.dart';
import '../models/product.dart';
import '../models/product_page.dart';

/// Каталогийн төлөв: хуудаслалт (infinite scroll), ангилал, debounce хайлт,
/// ачаалах / алдаа / хоосон төлөв.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider(
    this._repository, {
    this.pageSize = 20,
    this.debounce = const Duration(milliseconds: 400),
  });

  final ProductRepository _repository;
  final int pageSize;
  final Duration debounce;

  final List<Product> _products = [];
  List<String> _categories = [];
  String? _category;
  String _query = '';
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

  Timer? _debounceTimer;
  int _requestId = 0; // хуучин хүсэлтийн хариуг үл тоох

  List<Product> get products => List.unmodifiable(_products);
  List<String> get categories => _categories;
  String? get category => _category;
  String get query => _query;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;

  /// Анх нээхэд: ангиллууд + эхний хуудас.
  Future<void> loadInitial() async {
    await Future.wait([_loadCategories(), refresh()]);
  }

  Future<void> _loadCategories() async {
    try {
      _categories = await _repository.fetchCategories();
      notifyListeners();
    } on ApiException {
      // ангилал ачаалагдаагүй ч каталог ажиллана
    }
  }

  /// D1. Эхний хуудсыг дахин ачаална (pull-to-refresh, "Дахин оролдох", ангилал / хайлт солих).
  ///  - `final id = ++_requestId;` — хариу ирэхэд id өөрчлөгдсөн бол (шинэ хүсэлт эхэлсэн) үр дүнг хая
  ///  - _isLoading = true, _error = null, notifyListeners()
  ///  - _fetch(skip: 0) → _products-ийг солих, _hasMore = page.hasMore
  ///  - ApiException бол _products.clear(), _error = e.message
  ///  - finally: (id == _requestId үед) _isLoading = false, notifyListeners()
  Future<void> refresh() async {
    // TODO D1
    final id = ++_requestId;
    _isLoading = true;
    _isLoadingMore = false;
    _error = null;
    notifyListeners();
    try {
      final page = await _fetch(skip: 0);
      if (id != _requestId) return;
      _products
        ..clear()
        ..addAll(page.products);
      _hasMore = page.hasMore;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      _products.clear();
      _error = e.message;
    } finally {
      if (id == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// D2. Дараагийн хуудас: skip = _products.length.
  ///  - Ачаалж байгаа (_isLoading, _isLoadingMore), дуусчихсан (!_hasMore) эсвэл
  ///    алдаатай (_error != null) бол ЮУ Ч ХИЙХГҮЙ — давхар хүсэлтээс сэргийлнэ (тест 5.3)
  ///  - _isLoadingMore-ийг refresh-ийн _isLoading-той адил ашигла; ирсэн барааг addAll
  Future<void> loadMore() async {
    // TODO D2
    if (_isLoading || _isLoadingMore || !_hasMore || _error != null) return;
    final id = _requestId;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final page = await _fetch(skip: _products.length);
      if (id != _requestId) return;
      _products.addAll(page.products);
      _hasMore = page.hasMore;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      _error = e.message;
    } finally {
      if (id == _requestId) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  /// D3. Ангилал сонгох (null → бүгд): хайлтын таймерыг цуцалж, _query = '', дараа нь refresh().
  Future<void> setCategory(String? category) {
    // TODO D3
    _debounceTimer?.cancel();
    _query = '';
    _category = category;
    return refresh();
  }

  /// D4. Хайлт (debounce): _query = query.trim(); өмнөх Timer-ийг цуцалж,
  /// `Timer(debounce, () { _category = null; refresh(); })` шинээр эхлүүл.
  void setQuery(String query) {
    // TODO D4
    _query = query.trim();
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      _category = null;
      refresh();
    });
  }

  /// D5. _query хоосон биш бол _repository.search(...), үгүй бол
  /// _repository.fetchProducts(limit: pageSize, skip: skip, category: _category).
  Future<ProductPage> _fetch({required int skip}) {
    // TODO D5
    if (_query.isNotEmpty) {
      return _repository.search(_query, limit: pageSize, skip: skip);
    }
    return _repository.fetchProducts(limit: pageSize, skip: skip, category: _category);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
