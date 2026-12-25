import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/models/product.dart';
import 'package:shoplite/providers/cart_provider.dart';
import 'package:shoplite/screens/cart_screen.dart';
import 'package:shoplite/widgets/error_view.dart';
import 'package:shoplite/widgets/product_card.dart';

Widget cardWith(Product product) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 200,
        height: 320,
        child: ProductCard(product: product),
      ),
    ),
  ),
);

void main() {
  testWidgets('ProductCard: хөнгөлөлтийн хувь, хуучин ба шинэ үнийг харуулна', (
    tester,
  ) async {
    const product = Product(
      id: 1,
      title: 'Phone',
      price: 100,
      discountPercentage: 20,
      stock: 5,
    );

    await tester.pumpWidget(cardWith(product));

    expect(find.text('-20%'), findsOneWidget);
    expect(find.text(r'$80.00'), findsOneWidget);
    expect(find.text(r'$100.00'), findsOneWidget);
    expect(find.text('Дууссан'), findsNothing);
  });

  testWidgets('ProductCard: нөөц 0 бол "Дууссан" гэж харуулна', (tester) async {
    const product = Product(id: 1, title: 'Phone', price: 100, stock: 0);

    await tester.pumpWidget(cardWith(product));

    expect(find.text('Дууссан'), findsOneWidget);
  });

  testWidgets(
    'ErrorView: "Дахин оролдох" дарахад onRetry нэг удаа дуудагдана',
    (tester) async {
      var retries = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ErrorView(message: 'Сүлжээ алга', onRetry: () => retries++),
          ),
        ),
      );
      await tester.tap(find.text('Дахин оролдох'));

      expect(find.text('Сүлжээ алга'), findsOneWidget);
      expect(retries, 1);
    },
  );

  testWidgets(
    'CartScreen: сагс хоосон бол мессеж гарч, "Захиалах" товч харагдахгүй',
    (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => CartProvider(),
          child: const MaterialApp(home: CartScreen()),
        ),
      );

      expect(find.text('Сагс хоосон байна'), findsOneWidget);
      expect(find.text('Захиалах'), findsNothing);
    },
  );
}
