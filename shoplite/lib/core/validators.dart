// Формын талбарын шалгалт. TextFormField.validator: алдаагүй бол null,
// алдаатай бол хэрэглэгчид харуулах мессеж буцаана.
// Лаб 4-ийн хоёр функц хэвээр; Лаб 5-д доорх гурвыг нэмнэ (Даалгавар D1).

String? validateUsername(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Нэвтрэх нэрээ оруулна уу';
  if (v.length < 3) return 'Хамгийн багадаа 3 тэмдэгт';
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Нууц үгээ оруулна уу';
  if (v.length < 6) return 'Хамгийн багадаа 6 тэмдэгт';
  return null;
}

/// 5.1 Хоосон → 'Нэрээ оруулна уу'; 2-оос богино (trim) → 'Хамгийн багадаа 2 тэмдэгт'.
String? validateName(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Нэрээ оруулна уу';
  if (v.length < 2) return 'Хамгийн багадаа 2 тэмдэгт';
  return null;
}

/// 5.1 Монгол утасны дугаар: зайг хасаад 8 оронтой, 6–9-өөр эхэлнэ (жишээ: 99112233).
/// Хоосон → 'Утасны дугаараа оруулна уу'; буруу → 'Утасны дугаар 8 оронтой байна'.
/// Санаа: RegExp(r'^[6-9]\d{7}$').hasMatch(v)
String? validatePhone(String? value) {
  final v = value?.replaceAll(' ', '') ?? '';
  if (v.isEmpty) return 'Утасны дугаараа оруулна уу';
  if (!RegExp(r'^[6-9]\d{7}$').hasMatch(v)) return 'Утасны дугаар 8 оронтой байна';
  return null;
}

/// 5.1 Хоосон → 'Хаягаа оруулна уу'; 10-аас богино (trim) → 'Хаягаа дэлгэрэнгүй бичнэ үү'.
String? validateAddress(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Хаягаа оруулна уу';
  if (v.length < 10) return 'Хаягаа дэлгэрэнгүй бичнэ үү';
  return null;
}
