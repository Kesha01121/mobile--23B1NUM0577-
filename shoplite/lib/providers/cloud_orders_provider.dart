// Лаборатори 6 — Даалгавар C5.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/firebase/order_cloud_repository.dart';
import '../models/order.dart';
import '../models/order_status.dart';

/// Үүлэн дэх захиалгууд (Firestore) — бүх төхөөрөмжөөс хийсэн захиалга.
///
/// [bind]-ээр хэрэглэгч солигдох бүрт Firestore-ийн stream-д дахин
/// subscribe хийнэ. Гарахад (uid == null) жагсаалт хоосорно.
class CloudOrdersProvider extends ChangeNotifier {
  CloudOrdersProvider(this._repository);

  final OrderCloudRepository? _repository;
  StreamSubscription<List<Order>>? _subscription;

  String? _uid;
  List<Order> _orders = [];
  bool _isLoading = false;
  String? _error;

  bool get isAvailable => _repository != null;
  String? get uid => _uid;
  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Нэвтэрсэн хэрэглэгчийг холбоно. Ижил uid дахин ирвэл юу ч хийхгүй.
  void bind(String? uid) {
    if (uid == _uid) return;
    _subscription?.cancel();
    _subscription = null;
    _uid = uid;
    _orders = [];
    _error = null;
    _isLoading = uid != null && _repository != null;
    notifyListeners();
    if (!_isLoading) return;

    // TODO C5. _subscription = _repository!.watch(uid!).listen(
    //   (orders) { _orders = orders; _isLoading = false; _error = null; notifyListeners(); },
    //   onError: (Object e) { _isLoading = false; _error = 'Үүлнээс ачаалж чадсангүй: $e'; notifyListeners(); },
    // );
    _subscription = _repository!.watch(uid!).listen(
      (orders) {
        _orders = orders;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _isLoading = false;
        _error = 'Үүлнээс ачаалж чадсангүй: $e';
        notifyListeners();
      },
    );
  }

  /// Нэвтэрсэн бол захиалгыг upload хийнэ. Сүлжээгүй байсан ч Firestore
  /// бичилтийг дотооддоо хадгалаад, холбогдмогц илгээдэг (offline persistence).
  Future<bool> upload(Order order) async {
    // TODO C5. Нэвтрээгүй (_uid == null) бол false. Үгүй бол await _repository.upload(uid, order) → true;
    // алдаа гарвал _error бичиж, notifyListeners(), false.
    final uid = _uid;
    if (uid == null || _repository == null) return false;
    try {
      await _repository.upload(uid, order);
      return true;
    } catch (e) {
      _error = 'Үүлэнд хадгалж чадсангүй: $e';
      notifyListeners();
      return false;
    }
  }

  /// Энэ төхөөрөмжийн (SQLite) бүх захиалгыг үүл рүү хуулна.
  Future<int> uploadAll(List<Order> orders) async {
    final uid = _uid;
    if (uid == null || _repository == null) return 0;
    return _repository.uploadAll(uid, orders);
  }

  Future<bool> cancel(String remoteId) async {
    // TODO C5. _orders-оос remoteId-гаар хайж (where(...).firstOrNull), status.canCancel бол
    // await _repository!.updateStatus(uid, remoteId, OrderStatus.cancelled) → true. Бусад үед false.
    final uid = _uid;
    if (uid == null || _repository == null) return false;
    final order = _orders.where((o) => o.remoteId == remoteId).firstOrNull;
    if (order == null || !order.status.canCancel) return false;
    await _repository.updateStatus(uid, remoteId, OrderStatus.cancelled);
    return true;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
