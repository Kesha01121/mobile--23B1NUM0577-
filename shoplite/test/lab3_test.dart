// Лаборатори 3 — автомат тест (25). Ажиллуулах: flutter test test/lab3_test.dart
// Тестийг ӨӨРЧЛӨХГҮЙ байна уу.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/core/router.dart';
import 'package:shoplite/data/sample_products.dart';
import 'package:shoplite/models/cart.dart';
import 'package:shoplite/models/product.dart';
import 'package:shoplite/providers/cart_provider.dart';
import 'package:shoplite/providers/favorites_provider.dart';
import 'package:shoplite/providers/settings_provider.dart';
import 'package:shoplite/screens/cart_screen.dart';
import 'package:shoplite/screens/catalog_screen.dart';
import 'package:shoplite/screens/favorites_screen.dart';
import 'package:shoplite/screens/home_screen.dart';
import 'package:shoplite/screens/product_detail_screen.dart';

const bag = Product(id: 1, title: 'Bag', price: 50, stock: 3);
const shoe = Product(id: 2, title: 'Shoe', price: 20, discountPercentage: 50, stock: 10);

// sampleProducts-оос: дэлгэрэнгүй дэлгэцийн тестэд ашиглана.
final inStock = sampleProducts.firstWhere((p) => p.inStock);
final soldOut = sampleProducts.firstWhere((p) => !p.inStock);

/// Тест бүрт шинэ provider-ууд ба router.
class Harness {
  final cart = CartProvider();
  final favorites = FavoritesProvider();
  final settings = SettingsProvider();
  final GoRouter router;

  Harness([String location = '/']) : router = createRouter(initialLocation: location);

  Widget get app => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: favorites),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: MaterialApp.router(routerConfig: router),
      );

  // push() хийсэн замыг ч тооцно (хамгийн дээд match).
  String get location => router.routerDelegate.currentConfiguration.last.matchedLocation;
}

Future<Harness> pumpApp(WidgetTester tester, [String location = '/']) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = Harness(location);
  addTearDown(h.router.dispose);
  await tester.pumpWidget(h.app);
  await tester.pumpAndSettle();
  return h;
}

Finder navLabel(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  group('1. CartProvider', () {
    test('1.1 add → нийт тоо, дүн, notifyListeners', () {
      final cart = CartProvider();
      var notified = 0;
      cart.addListener(() => notified++);
      cart.add(bag);
      cart.add(shoe, quantity: 2);
      expect(notified, 2);
      expect(cart.totalQuantity, 3);
      expect(cart.totalPrice, 70.0);
      expect(cart.isEmpty, isFalse);
    });

    test('1.2 ижил барааг дахин нэмэхэд тоо нэмэгдэнэ; quantityOf', () {
      final cart = CartProvider()
        ..add(bag)
        ..add(bag);
      expect(cart.items.length, 1);
      expect(cart.quantityOf(bag.id), 2);
      expect(cart.quantityOf(999), 0);
    });

    test('1.3 нөөцөөс хэтэрвэл OutOfStockException, мэдэгдэхгүй', () {
      final cart = CartProvider()..add(bag, quantity: 3);
      var notified = 0;
      cart.addListener(() => notified++);
      expect(() => cart.add(bag), throwsA(isA<OutOfStockException>()));
      expect(notified, 0);
      expect(cart.quantityOf(bag.id), 3);
    });

    test('1.4 decrease, remove, clear мэдэгдэнэ', () {
      final cart = CartProvider()
        ..add(bag, quantity: 2)
        ..add(shoe);
      var notified = 0;
      cart.addListener(() => notified++);
      cart.decrease(bag.id);
      expect(cart.quantityOf(bag.id), 1);
      cart.remove(shoe.id);
      expect(cart.quantityOf(shoe.id), 0);
      cart.clear();
      expect(cart.isEmpty, isTrue);
      expect(notified, 3);
    });

    test('1.5 items-ийг гаднаас өөрчлөх боломжгүй', () {
      final cart = CartProvider()..add(bag);
      expect(() => cart.items.add(CartItem(shoe, 1)), throwsUnsupportedError);
    });
  });

  group('2. Favorites, Settings', () {
    test('2.1 FavoritesProvider.toggle нэмж / хасна', () {
      final fav = FavoritesProvider();
      var notified = 0;
      fav.addListener(() => notified++);
      fav.toggle(bag);
      expect(fav.isFavorite(bag.id), isTrue);
      expect(fav.count, 1);
      fav.toggle(bag);
      expect(fav.isFavorite(bag.id), isFalse);
      expect(notified, 2);
    });

    test('2.2 FavoritesProvider.items — Product жагсаалт', () {
      final fav = FavoritesProvider()
        ..toggle(bag)
        ..toggle(shoe);
      expect(fav.items, [bag, shoe]);
      expect(() => fav.items.clear(), throwsUnsupportedError);
    });

    test('2.3 SettingsProvider — анхдагч light, setDarkMode', () {
      final s = SettingsProvider();
      expect(s.themeMode, ThemeMode.light);
      expect(s.isDark, isFalse);
      var notified = 0;
      s.addListener(() => notified++);
      s.setDarkMode(true);
      expect(s.themeMode, ThemeMode.dark);
      expect(s.isDark, isTrue);
      s.setDarkMode(true); // өөрчлөлтгүй — мэдэгдэхгүй
      expect(notified, 1);
    });

    testWidgets('2.4 Профайл: харанхуй горим SettingsProvider-оор', (tester) async {
      final h = await pumpApp(tester, '/profile');
      await tester.tap(find.widgetWithText(SwitchListTile, 'Харанхуй горим'));
      await tester.pumpAndSettle();
      expect(h.settings.isDark, isTrue);
    });
  });

  group('3. Router', () {
    testWidgets('3.1 "/" → HomeScreen, NavigationBar-тай', (tester) async {
      final h = await pumpApp(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(h.location, '/');
    });

    testWidgets('3.2 таб дарахад зам өөрчлөгдөнө', (tester) async {
      final h = await pumpApp(tester);
      await tester.tap(navLabel('Каталог'));
      await tester.pumpAndSettle();
      expect(h.location, '/catalog');
      expect(find.byType(CatalogScreen), findsOneWidget);
      await tester.tap(navLabel('Сагс'));
      await tester.pumpAndSettle();
      expect(h.location, '/cart');
      await tester.tap(navLabel('Профайл'));
      await tester.pumpAndSettle();
      expect(h.location, '/profile');
    });

    testWidgets('3.3 /product/:id → ProductDetailScreen(productId)', (tester) async {
      await pumpApp(tester, '/product/${inStock.id}');
      final screen = tester.widget<ProductDetailScreen>(find.byType(ProductDetailScreen));
      expect(screen.productId, inStock.id);
      expect(find.text(inStock.description), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('3.4 байхгүй id → "Бараа олдсонгүй"', (tester) async {
      await pumpApp(tester, '/product/987654');
      expect(find.text('Бараа олдсонгүй'), findsOneWidget);
    });

    testWidgets('3.5 Каталог → карт дарах → дэлгэрэнгүй → буцах', (tester) async {
      final h = await pumpApp(tester, '/catalog');
      await tester.tap(find.text(sampleProducts.first.title).first);
      await tester.pumpAndSettle();
      expect(h.location, '/product/${sampleProducts.first.id}');
      expect(find.byType(ProductDetailScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(h.location, '/catalog');
      expect(find.byType(CatalogScreen), findsOneWidget);
    });
  });

  group('4. Дэлгэрэнгүй дэлгэц', () {
    testWidgets('4.1 нэр, үнэ, нөөц харуулна', (tester) async {
      await pumpApp(tester, '/product/${inStock.id}');
      expect(find.text(inStock.title), findsWidgets);
      expect(find.text(inStock.discountedPrice.asPrice), findsOneWidget);
      expect(find.textContaining('${inStock.stock}'), findsWidgets);
    });

    testWidgets('4.2 "Сагсанд нэмэх" → CartProvider + SnackBar', (tester) async {
      final h = await pumpApp(tester, '/product/${inStock.id}');
      await tester.tap(find.widgetWithText(FilledButton, 'Сагсанд нэмэх'));
      await tester.pump();
      expect(h.cart.quantityOf(inStock.id), 1);
      expect(find.text('Сагсанд нэмэгдлээ'), findsOneWidget);
    });

    testWidgets('4.3 нөөц дууссан бол товч идэвхгүй', (tester) async {
      await pumpApp(tester, '/product/${soldOut.id}');
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('4.4 зүрх дарахад дуртайд нэмэгдэж, icon солигдоно', (tester) async {
      final h = await pumpApp(tester, '/product/${inStock.id}');
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      expect(h.favorites.isFavorite(inStock.id), isTrue);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('4.5 /favorites дуртай барааг жагсаана', (tester) async {
      final h = Harness('/favorites');
      addTearDown(h.router.dispose);
      h.favorites.toggle(bag);
      await tester.pumpWidget(h.app);
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesScreen), findsOneWidget);
      expect(find.text('Bag'), findsOneWidget);
      h.favorites.toggle(bag);
      await tester.pump();
      expect(find.text('Дуртай бараа алга'), findsOneWidget);
    });
  });

  group('5. Сагсны дэлгэц', () {
    Future<Harness> pumpCart(WidgetTester tester, {bool withItems = true}) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = Harness('/cart');
      addTearDown(h.router.dispose);
      if (withItems) {
        h.cart
          ..add(bag, quantity: 2)
          ..add(shoe);
      }
      await tester.pumpWidget(h.app);
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('5.1 хоосон үед "Сагс хоосон байна"', (tester) async {
      await pumpCart(tester, withItems: false);
      expect(find.byType(CartScreen), findsOneWidget);
      expect(find.text('Сагс хоосон байна'), findsOneWidget);
    });

    testWidgets('5.2 бараа, тоо, нийт дүн харуулна', (tester) async {
      await pumpCart(tester);
      expect(find.text('Bag'), findsOneWidget);
      expect(find.text('Shoe'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('\$110.00'), findsOneWidget); // 2 × 50 + 10
    });

    testWidgets('5.3 + / − товч тоог өөрчилнө', (tester) async {
      final h = await pumpCart(tester);
      final bagTile = find.ancestor(of: find.text('Bag'), matching: find.byType(ListTile));
      await tester.tap(find.descendant(of: bagTile, matching: find.byIcon(Icons.add_circle_outline)));
      await tester.pump();
      expect(h.cart.quantityOf(bag.id), 3);
      await tester.tap(find.descendant(of: bagTile, matching: find.byIcon(Icons.remove_circle_outline)));
      await tester.pump();
      expect(h.cart.quantityOf(bag.id), 2);
      expect(find.text('\$110.00'), findsOneWidget);
    });

    testWidgets('5.4 нөөцөөс хэтрэхэд SnackBar, crash хийхгүй', (tester) async {
      final h = await pumpCart(tester);
      final bagTile = find.ancestor(of: find.text('Bag'), matching: find.byType(ListTile));
      await tester.tap(find.descendant(of: bagTile, matching: find.byIcon(Icons.add_circle_outline)));
      await tester.pump();
      await tester.tap(find.descendant(of: bagTile, matching: find.byIcon(Icons.add_circle_outline)));
      await tester.pump();
      expect(h.cart.quantityOf(bag.id), 3);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('5.5 зүүн тийш шудрахад (Dismissible) устгана', (tester) async {
      final h = await pumpCart(tester);
      expect(find.byType(Dismissible), findsNWidgets(2));
      await tester.drag(find.text('Shoe'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(h.cart.quantityOf(shoe.id), 0);
      expect(find.text('Shoe'), findsNothing);
    });

    testWidgets('5.6 NavigationBar-ийн сагсанд Badge (нийт тоо)', (tester) async {
      final h = await pumpApp(tester);
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.byType(Badge)), findsWidgets);
      h.cart.add(shoe, quantity: 4);
      await tester.pump();
      expect(find.descendant(of: find.byType(Badge), matching: find.text('4')), findsOneWidget);
    });
  });
}
