// Лаборатори 4 — Даалгавар C. dummyjson.com-ийн нэвтрэлт. Туршилтын хэрэглэгч: emilys / emilyspass

// ignore_for_file: unused_field

import '../models/user.dart';
import 'api_client.dart';

/// Амжилттай нэвтэрсний үр дүн: токен ба хэрэглэгч (Dart 3 record).
/// Үүсгэх: `(token: 'abc', user: user)`, унших: `session.token`, `session.user`.
typedef AuthSession = ({String token, User user});

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// C6. POST /auth/login, body: {"username", "password", "expiresInMins": 60}
  /// Хариу: {"accessToken": "...", "id": 1, "username": "emilys", ...}
  /// → токен нь json['accessToken'], хэрэглэгч нь User.fromJson(json).
  /// Буруу нууц үг бол ApiClient ApiException(statusCode: 400) шиднэ.
  Future<AuthSession> login(String username, String password) async {
    // TODO C6: _api.post('/auth/login', body: {...})
    final json = await _api.post('/auth/login', body: {
      'username': username,
      'password': password,
      'expiresInMins': 60,
    }) as Map<String, dynamic>;
    return (token: json['accessToken'] as String, user: User.fromJson(json));
  }

  /// C7. GET /auth/me — header: Authorization: Bearer <токен> (`_api.get(path, token: token)`).
  Future<User> me(String token) async {
    // TODO C7
    final json = await _api.get('/auth/me', token: token);
    return User.fromJson(json as Map<String, dynamic>);
  }
}
