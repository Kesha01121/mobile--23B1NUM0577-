// Лаборатори 6 — Даалгавар D2–D3.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/firebase/favorites_cloud_repository.dart';
import '../models/product.dart';

/// Дуртай бараа. Product-ийг бүтнээр нь (toJson) shared_preferences-д
/// хадгалдаг тул сүлжээгүй үед ч жагсаалт харагдана.
///
/// Лаб 6: [attachCloud]-оор Firebase хэрэглэгчтэй холбовол локал ба
/// үүлэн жагсаалтыг нэгтгэж (union), цаашдын өөрчлөлтийг хоёуланд нь бичнэ.
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider([this._prefs]) {
    for (final raw in _prefs?.getStringList(storageKey) ?? const <String>[]) {
      final product = Product.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      _items[product.id] = product;
    }
  }

  static const storageKey = 'favorites';

  final SharedPreferences? _prefs;
  final Map<int, Product> _items = {};

  FavoritesCloudRepository? _cloud;
  String? _uid;

  List<Product> get items => List.unmodifiable(_items.values);
  int get count => _items.length;
  String? get cloudUid => _uid;

  bool isFavorite(int productId) => _items.containsKey(productId);

  void toggle(Product product) {
    final removed = _items.remove(product.id) != null;
    if (!removed) _items[product.id] = product;
    notifyListeners();
    _persist();

    // TODO D3. Write-through: _cloud, _uid хоёул null биш бол
    // removed ? _cloud.remove(uid, product.id) : _cloud.add(uid, product)
    // (await хийхгүй — UI түгжихгүй). removed хувьсагчийг ашиглана.
    final cloud = _cloud;
    final uid = _uid;
    if (cloud == null || uid == null) return;
    removed ? cloud.remove(uid, product.id) : cloud.add(uid, product);
  }

  /// Нэвтрэх үед: үүлэн жагсаалтыг татаж локалтай нэгтгээд, үүлэнд
  /// байхгүйг нь upload хийнэ. Гарах үед (uid == null) холбоосыг салгана —
  /// локал жагсаалт хэвээр үлдэнэ.
  Future<void> attachCloud(FavoritesCloudRepository? cloud, String? uid) async {
    _cloud = cloud;
    _uid = uid;
    if (cloud == null || uid == null) return;

    // TODO D2.
    // 1) remote = await cloud.fetch(uid)
    // 2) локалд байгаа ч үүлэнд байхгүй барааг (localOnly) cloud.addAll(uid, localOnly)
    // 3) үүлэнд байгаа ч локалд байхгүйг _items-д нэмнэ
    // 4) _items өөрчлөгдсөн бол notifyListeners() ба _persist()
    final remote = await cloud.fetch(uid);
    final remoteIds = {for (final p in remote) p.id};
    final localOnly = _items.values.where((p) => !remoteIds.contains(p.id)).toList();
    if (localOnly.isNotEmpty) await cloud.addAll(uid, localOnly);
    var changed = false;
    for (final p in remote) {
      if (!_items.containsKey(p.id)) {
        _items[p.id] = p;
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
      _persist();
    }
  }

  void _persist() =>
      _prefs?.setStringList(storageKey, [for (final p in _items.values) jsonEncode(p.toJson())]);
}
