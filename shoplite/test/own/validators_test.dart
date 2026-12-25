import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/validators.dart';

void main() {
  test(
    'validatePhone: зөвхөн 6–9-өөр эхэлсэн 8 оронтой дугаарыг зөвшөөрнө',
    () {
      expect(validatePhone('99112233'), isNull);
      expect(validatePhone('9911 2233'), isNull);
      expect(validatePhone(''), 'Утасны дугаараа оруулна уу');
      expect(validatePhone('9911223'), 'Утасны дугаар 8 оронтой байна');
      expect(validatePhone('991122334'), 'Утасны дугаар 8 оронтой байна');
      expect(validatePhone('19112233'), 'Утасны дугаар 8 оронтой байна');
    },
  );

  test('validateAddress: 10 тэмдэгтээс богино хаягийг зөвшөөрөхгүй', () {
    expect(validateAddress(null), 'Хаягаа оруулна уу');
    expect(validateAddress('   '), 'Хаягаа оруулна уу');
    expect(validateAddress('123456789'), 'Хаягаа дэлгэрэнгүй бичнэ үү');
    expect(validateAddress('1234567890'), isNull);
  });
}
