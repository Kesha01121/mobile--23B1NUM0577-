// Лаборатори 5 — Даалгавар B3. orders, order_items хүснэгтийн CRUD.
// Анхаар: WHERE-д утгыг хэзээ ч '$id' гэж залгахгүй — where: 'id = ?', whereArgs: [id].

import 'package:sqflite/sqflite.dart';

import '../../models/order.dart';
import '../../models/order_status.dart';

/// orders, order_items хүснэгтийн CRUD (Data Access Object).
class OrderDao {
  OrderDao(this._db);

  final Database _db;

  /// 2.2 Захиалга ба мөрүүдийг НЭГ transaction-д хадгалж, шинэ id буцаана.
  /// - _db.transaction((txn) async { ... }) — дотор нь зөвхөн txn ашигла
  /// - txn.insert('orders', order.toMap()..remove('id')) → id
  /// - мөр бүрийг txn.batch()-д batch.insert('order_items', item.toMap(id)), commit
  Future<int> insert(Order order) {
    return _db.transaction((txn) async {
      final id = await txn.insert('orders', order.toMap()..remove('id'));
      final batch = txn.batch();
      for (final item in order.items) {
        batch.insert('order_items', item.toMap(id));
      }
      await batch.commit(noResult: true);
      return id;
    });
  }

  /// 2.4 Бүх захиалга, шинэ нь эхэндээ (orderBy: 'created_at DESC, id DESC'),
  /// захиалга бүрийн мөрүүдтэй (_itemsOf).
  Future<List<Order>> getAll() async {
    final rows = await _db.query('orders', orderBy: 'created_at DESC, id DESC');
    return [
      for (final row in rows) Order.fromMap(row, await _itemsOf(row['id'] as int)),
    ];
  }

  /// 2.3 Нэг захиалга; байхгүй бол null.
  Future<Order?> getById(int id) async {
    final rows = await _db.query('orders', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Order.fromMap(rows.first, await _itemsOf(id));
  }

  /// 2.5 Төлөв шинэчлэх. Өөрчлөгдсөн мөрийн тоог буцаана (0 — ийм захиалга байхгүй).
  Future<int> updateStatus(int id, OrderStatus status) {
    return _db.update('orders', {'status': status.name}, where: 'id = ?', whereArgs: [id]);
  }

  /// 2.6 Устгах. ON DELETE CASCADE — мөрүүд нь хамт устна.
  Future<int> delete(int id) {
    return _db.delete('orders', where: 'id = ?', whereArgs: [id]);
  }

  /// 2.3 Нэг захиалгын мөрүүд (orderBy: 'id'). Санаа: rows.map(OrderItem.fromMap).toList()
  Future<List<OrderItem>> _itemsOf(int orderId) async {
    final rows = await _db.query('order_items', where: 'order_id = ?', whereArgs: [orderId], orderBy: 'id');
    return rows.map(OrderItem.fromMap).toList();
  }
}
