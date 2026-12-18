// Лаборатори 5 — Даалгавар C2. Нэвтрэх токен хадгалах.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Нэвтрэх токен хадгалах газар. Интерфейсээр салгасан тул тестэд
/// [MemoryTokenStorage], бодит аппад [SecureTokenStorage] ашиглана.
abstract interface class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Android Keystore / iOS Keychain-д шифрлэж хадгална.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'auth_token';
  final FlutterSecureStorage _storage;

  // TODO 4.x _storage.read / write / delete(key: _key)-ийг ашиглан гурван аргыг хэрэгжүүл.
  // (Тест эмулятор дээр биш компьютер дээр ажилладаг тул энэ классыг шууд шалгахгүй —
  //  аппыг emulator дээр хааж нээгээд auto-login ажиллаж байгаагаар шалгана.)

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// Санах ойд (апп хаахад алга болно) — тест болон анхдагч утга (бэлэн).
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
