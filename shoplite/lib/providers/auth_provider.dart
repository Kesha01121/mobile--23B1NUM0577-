// Лаборатори 5 — Даалгавар C2. Токен хадгалах ба auto-login.
// (Лаб 4-ийн AuthProvider-ийг энэ файлаар солино. login() Лаб 4-тэй ижил, зөвхөн
//  токен хадгалах мөр нэмэгдэнэ.)

import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/auth_repository.dart';
import '../data/local/token_storage.dart';
import '../models/user.dart';

/// Нэвтрэлтийн төлөв. Токеныг [TokenStorage]-д хадгалж, апп дахин нээгдэхэд
/// [restore]-оор автоматаар нэвтэрнэ (auto-login).
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository, {TokenStorage? storage}) : _storage = storage ?? MemoryTokenStorage();

  final AuthRepository _repository;
  final TokenStorage _storage;

  User? _user;
  String? _token;
  bool _isLoading = false;
  bool _isRestoring = false;
  String? _error;

  User? get user => _user;
  String? get token => _token;
  bool get isLoggedIn => _token != null;
  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;
  String? get error => _error;

  /// Амжилттай бол true. Алдаа гарвал [error]-д мессеж бичиж false буцаана.
  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final session = await _repository.login(username.trim(), password);
      _token = session.token;
      _user = session.user;
      // TODO 4.1 токеныг хадгал: await _storage.write(session.token);
      await _storage.write(session.token);
      return true;
    } on ApiException catch (e) {
      _error = e.statusCode == 400 ? 'Нэвтрэх нэр эсвэл нууц үг буруу' : e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 4.2–4.4 Хадгалсан токеноор /auth/me дуудаж сэргээнэ.
  /// - токен байхгүй (null) → юу ч хийхгүй
  /// - _isRestoring = true, notify
  /// - _repository.me(saved) амжилттай → _user, _token олгоно
  /// - ApiException statusCode 401 → _storage.clear(); бусад алдаа (сүлжээгүй) → токеныг ҮЛДЭЭНЭ
  /// - finally: _isRestoring = false, notify
  Future<void> restore() async {
    // TODO 4.2–4.4 (app.dart үүнийг апп эхлэхэд дууддаг тул алдаа шидэхгүйгээр хоосон үлдээв)
    final saved = await _storage.read();
    if (saved == null) return;
    _isRestoring = true;
    notifyListeners();
    try {
      _user = await _repository.me(saved);
      _token = saved;
    } on ApiException catch (e) {
      if (e.statusCode == 401) await _storage.clear();
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  /// 4.5 Гарах: санах ойг цэвэрлэж, notify, дараа нь _storage.clear().
  Future<void> logout() async {
    _token = null;
    _user = null;
    notifyListeners();
    // TODO 4.5 await _storage.clear();
    await _storage.clear();
  }
}
