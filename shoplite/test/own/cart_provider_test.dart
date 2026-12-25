import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/models/cart.dart';
import 'package:shoplite/models/product.dart';
import 'package:shoplite/providers/cart_provider.dart';

void main() {
  const product = Product(id: 1, title: 'Phone', price: 100, stock: 2);

  test('CartProvider.add: ижил барааны тоог нэмж, UI-д мэдэгдэнэ', () {
    final cart = CartProvider();
    var notified = 0;
    cart.addListener(() => notified++);

    cart.add(product);
    cart.add(product);

    expect(cart.items.length, 1);
    expect(cart.quantityOf(1), 2);
    expect(cart.totalPrice, 200);
    expect(notified, 2);
  });

  test(
    'CartProvider.add: нөөцөөс хэтэрвэл алдаа шидэж, сагс өөрчлөгдөхгүй',
    () {
      final cart = CartProvider()..add(product, quantity: 2);
      var notified = 0;
      cart.addListener(() => notified++);

      expect(() => cart.add(product), throwsA(isA<OutOfStockException>()));

      expect(cart.quantityOf(1), 2);
      expect(notified, 0);
    },
  );
}
