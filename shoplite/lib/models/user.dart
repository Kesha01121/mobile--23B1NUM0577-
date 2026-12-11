// Лаборатори 4 — Даалгавар B. dummyjson.com-ийн хэрэглэгч (/auth/login, /auth/me).
//
// JSON жишээ:
// {"id": 1, "username": "emilys", "email": "emily.johnson@x.dummyjson.com",
//  "firstName": "Emily", "lastName": "Johnson", "image": "https://dummyjson.com/icon/emilys/128"}

class User {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String image;

  const User({
    required this.id,
    required this.username,
    this.email = '',
    this.firstName = '',
    this.lastName = '',
    this.image = '',
  });

  /// B1. JSON → User.
  /// - id, username заавал байна (`as int`, `as String`).
  /// - Бусад талбар байхгүй (null) бол '' (`as String? ?? ''`).
  factory User.fromJson(Map<String, dynamic> json) {
    // TODO B1
    return User(
      id: json['id'] as int,
      username: json['username'] as String,
      email: json['email'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      image: json['image'] as String? ?? '',
    );
  }

  /// B2. "Emily Johnson". firstName, lastName хоёулаа хоосон бол username.
  String get fullName {
    // TODO B2: '$firstName $lastName'.trim() — хоосон бол username
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? username : name;
  }
}
