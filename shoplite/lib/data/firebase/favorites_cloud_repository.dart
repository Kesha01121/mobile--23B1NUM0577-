// Лаборатори 6 — Даалгавар D1.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/product.dart';

/// Дуртай барааг Firestore-д хадгална.
///
///   users/{uid}/favorites/{productId}   ← Product.toJson()
class FavoritesCloudRepository {
  FavoritesCloudRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _db.collection('users').doc(uid).collection('favorites');

  Future<List<Product>> fetch(String uid) async {
    // TODO D1. _favorites(uid).get() → doc бүрийг Product.fromJson(d.data())
    final snap = await _favorites(uid).get();
    return [for (final d in snap.docs) Product.fromJson(d.data())];
  }

  /// TODO D1. _favorites(uid).doc('${product.id}').set(product.toJson())
  Future<void> add(String uid, Product product) =>
      _favorites(uid).doc('${product.id}').set(product.toJson());

  /// TODO D1. _favorites(uid).doc('$productId').delete()
  Future<void> remove(String uid, int productId) => _favorites(uid).doc('$productId').delete();

  /// Олон барааг нэг batch-аар нэмнэ (нэвтэрсэн үеийн нэгтгэл).
  Future<void> addAll(String uid, Iterable<Product> products) async {
    // TODO D1. _db.batch() ашиглан бүгдийг нэг дор set хийгээд commit.
    final batch = _db.batch();
    for (final p in products) {
      batch.set(_favorites(uid).doc('${p.id}'), p.toJson());
    }
    await batch.commit();
  }
}
