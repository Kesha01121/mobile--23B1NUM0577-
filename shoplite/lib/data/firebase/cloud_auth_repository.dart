// Лаборатори 6 — Даалгавар B1–B3. Firebase Authentication.

import 'package:firebase_auth/firebase_auth.dart';
// ignore_for_file: unused_import

import '../../models/cloud_user.dart';

/// Хэрэглэгчид харуулах алдаа. UI нь FirebaseAuthException-ий кодыг мэдэх
/// шаардлагагүй — зөвхөн [message]-ийг харуулна.
class CloudAuthException implements Exception {
  const CloudAuthException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'CloudAuthException($code): $message';
}

/// FirebaseAuthException.code → монгол мессеж.
/// Кодын жагсаалт: https://firebase.google.com/docs/auth/admin/errors
///
/// TODO B1. switch expression ашигла. Наад зах нь:
///   invalid-email                 → 'И-мэйл буруу байна'
///   user-not-found, wrong-password,
///   invalid-credential            → 'И-мэйл эсвэл нууц үг буруу'
///   email-already-in-use          → 'Энэ и-мэйлээр бүртгэл үүссэн байна'
///   weak-password                 → 'Нууц үг хэт сул (≥ 6 тэмдэгт)'
///   too-many-requests             → 'Хэт олон оролдлого. Түр хүлээгээд дахин оролдоно уу'
///   network-request-failed        → 'Интернэт холболтоо шалгана уу'
///   бусад (_)                     → 'Алдаа гарлаа ($code)'
String authErrorMessage(String code) => switch (code) {
      'invalid-email' => 'И-мэйл буруу байна',
      'user-not-found' || 'wrong-password' || 'invalid-credential' => 'И-мэйл эсвэл нууц үг буруу',
      'email-already-in-use' => 'Энэ и-мэйлээр бүртгэл үүссэн байна',
      'weak-password' => 'Нууц үг хэт сул (≥ 6 тэмдэгт)',
      'too-many-requests' => 'Хэт олон оролдлого. Түр хүлээгээд дахин оролдоно уу',
      'network-request-failed' => 'Интернэт холболтоо шалгана уу',
      _ => 'Алдаа гарлаа ($code)',
    };

/// Firebase Authentication-ийг боож өгнө (Repository pattern).
///
/// [FirebaseAuth]-ийг гаднаас авдаг тул тестэд `MockFirebaseAuth`
/// (firebase_auth_mocks) өгч болно — Firebase.initializeApp хэрэггүй.
class CloudAuthRepository {
  CloudAuthRepository(this._auth);

  final FirebaseAuth _auth;

  CloudUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : CloudUser.fromFirebase(user);
  }

  /// Нэвтрэх / гарах / нэр солих бүрт шинэ утга цацна (Stream).
  Stream<CloudUser?> userChanges() =>
      _auth.userChanges().map((u) => u == null ? null : CloudUser.fromFirebase(u));

  /// B2. _auth.signInWithEmailAndPassword(email: email.trim(), password: …) →
  /// CloudUser.fromFirebase(cred.user!). _guard(...)-аар боож алдааг хөрвүүлнэ.
  Future<CloudUser> signIn(String email, String password) => _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
        return CloudUser.fromFirebase(cred.user!);
      });

  /// Шинэ бүртгэл үүсгээд нэрийг (displayName) хадгална.
  /// B2. createUserWithEmailAndPassword → user.updateDisplayName(name.trim()) →
  /// user.reload() → CloudUser.fromFirebase(_auth.currentUser ?? user).
  Future<CloudUser> register(String name, String email, String password) => _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        final user = cred.user!;
        await user.updateDisplayName(name.trim());
        await user.reload();
        return CloudUser.fromFirebase(_auth.currentUser ?? user);
      });

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() => _auth.signOut();

  Future<T> _guard<T>(Future<T> Function() action) async {
    // TODO B3. action()-ийг await хийж, FirebaseAuthException барьвал
    // CloudAuthException(e.code, authErrorMessage(e.code)) шиднэ.
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw CloudAuthException(e.code, authErrorMessage(e.code));
    }
  }
}
