// Лаборатори 4 — Даалгавар E2.

// ignore_for_file: unused_field, unused_import, prefer_final_fields
import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/auth_repository.dart';
import '../models/user.dart';

/// Нэвтрэлтийн төлөв.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  User? _user;
  String? _token;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  String? get token => _token;
  bool get isLoggedIn => _token != null;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// E2. Нэвтрэх. Амжилттай бол true, алдаатай бол [error]-д мессеж бичиж false.
  ///  - _isLoading = true, _error = null, notifyListeners() (товч идэвхгүй болно)
  ///  - _repository.login(username.trim(), password) → _token = session.token, _user = session.user
  ///  - ApiException: statusCode 400 бол 'Нэвтрэх нэр эсвэл нууц үг буруу', бусад үед e.message
  ///  - finally: _isLoading = false, notifyListeners()
  Future<bool> login(String username, String password) async {
    // TODO E2
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final session = await _repository.login(username.trim(), password);
      _token = session.token;
      _user = session.user;
      return true;
    } on ApiException catch (e) {
      _error = e.statusCode == 400 ? 'Нэвтрэх нэр эсвэл нууц үг буруу' : e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void logout() {
    _token = null;
    _user = null;
    notifyListeners();
  }
}
