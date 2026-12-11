// Лаборатори 4 — Даалгавар E1. Формын талбарын шалгалт.
// TextFormField.validator: алдаагүй бол null, алдаатай бол хэрэглэгчид харуулах мессеж.
// Мессежүүдийг яг ингэж бичнэ (тест шалгана):
//   validateUsername: 'Нэвтрэх нэрээ оруулна уу' (хоосон / зөвхөн зай), 'Хамгийн багадаа 3 тэмдэгт'
//   validatePassword: 'Нууц үгээ оруулна уу' (хоосон),                'Хамгийн багадаа 6 тэмдэгт'

String? validateUsername(String? value) {
  // TODO E1: value null байж болно → value?.trim() ?? ''
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Нэвтрэх нэрээ оруулна уу';
  if (v.length < 3) return 'Хамгийн багадаа 3 тэмдэгт';
  return null;
}

String? validatePassword(String? value) {
  // TODO E1: нууц үгийг trim хийхгүй (зай нь нууц үгийн нэг хэсэг байж болно)
  final v = value ?? '';
  if (v.isEmpty) return 'Нууц үгээ оруулна уу';
  if (v.length < 6) return 'Хамгийн багадаа 6 тэмдэгт';
  return null;
}
