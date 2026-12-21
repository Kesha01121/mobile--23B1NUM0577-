import 'package:firebase_auth/firebase_auth.dart' as fb;

/// Firebase Authentication-ий хэрэглэгч (Лаб 6).
///
/// dummyjson-ийн [User]-ээс тусдаа: dummyjson нь дэлгүүрийн API-ийн бүртгэл,
/// харин Firebase нь бидний өөрсдийн backend — захиалга, дуртай бараа,
/// push токеныг хэрэглэгч бүрээр хадгална.
class CloudUser {
  final String uid;
  final String email;
  final String displayName;

  const CloudUser({required this.uid, this.email = '', this.displayName = ''});

  factory CloudUser.fromFirebase(fb.User user) => CloudUser(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? '',
      );

  /// Нэр байхгүй бол и-мэйлийн @-аас өмнөх хэсэг.
  String get label {
    if (displayName.trim().isNotEmpty) return displayName.trim();
    final at = email.indexOf('@');
    return at > 0 ? email.substring(0, at) : email;
  }
}
