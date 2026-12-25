import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/catalog_utils.dart';
import 'package:shoplite/models/cart.dart';
import 'package:shoplite/models/order.dart';
import 'package:shoplite/models/product.dart';

void main() {
  test('Product.fromJson: дутуу талбарт анхны утга өгнө', () {
    final product = Product.fromJson({'id': 1, 'title': 'Phone', 'price': 100});

    expect(product.price, 100.0);
    expect(product.description, '');
    expect(product.discountPercentage, 0);
    expect(product.category, '');
    expect(product.inStock, isFalse);
  });

  test('Order.total: хөнгөлөлттэй үнэ × тоо + хүргэлтийн үнэ', () {
    const phone = Product(
      id: 1,
      title: 'Phone',
      price: 100,
      discountPercentage: 10,
      stock: 5,
    );
    const cable = Product(id: 2, title: 'Cable', price: 20, stock: 5);

    final order = Order.fromCart(
      const [CartItem(phone, 2), CartItem(cable, 1)],
      customerName: 'Бат',
      phone: '99112233',
      address: 'БЗД, 1-р хороо, 10-р байр',
      delivery: DeliveryMethod.express,
    );

    expect(order.itemsTotal, 200);
    expect(order.total, 215);
  });

  test('filterProducts: ангилал ба хайлтыг хамтад нь, том жижиг үсэг ялгахгүй шүүнэ', () {
    const products = [
      Product(id: 1, title: 'Red Lipstick', price: 10, category: 'beauty'),
      Product(id: 2, title: 'Red Laptop', price: 900, category: 'laptops'),
      Product(id: 3, title: 'Mascara', price: 12, category: 'beauty'),
    ];

    final result = filterProducts(products, category: 'beauty', query: ' RED ');

    expect(result.map((p) => p.id), [1]);
  });
}
