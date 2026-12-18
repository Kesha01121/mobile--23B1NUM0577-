// Лаборатори 5 — автомат тест (25). Ажиллуулах: flutter test test/lab5_test.dart
// SQLite: sqflite_common_ffi (санах ойд), shared_preferences: mock утга,
// сүлжээ: MockClient. Тестийг ӨӨРЧЛӨХГҮЙ байна уу.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shoplite/app.dart';
import 'package:shoplite/core/validators.dart';
import 'package:shoplite/data/api_client.dart';
import 'package:shoplite/data/auth_repository.dart';
import 'package:shoplite/data/local/app_database.dart';
import 'package:shoplite/data/local/order_dao.dart';
import 'package:shoplite/data/local/token_storage.dart';
import 'package:shoplite/models/cart.dart';
import 'package:shoplite/models/order.dart';
import 'package:shoplite/models/order_status.dart';
import 'package:shoplite/models/product.dart';
import 'package:shoplite/providers/auth_provider.dart';
import 'package:shoplite/providers/cart_provider.dart';
import 'package:shoplite/providers/favorites_provider.dart';
import 'package:shoplite/providers/orders_provider.dart';
import 'package:shoplite/providers/settings_provider.dart';
import 'package:shoplite/screens/checkout_screen.dart';
import 'package:shoplite/screens/login_screen.dart';
import 'package:shoplite/screens/orders_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const bag = Product(id: 1, title: 'Bag', price: 50, discountPercentage: 10, stock: 5);
const shoe = Product(id: 2, title: 'Shoe', price: 20, stock: 10);

Order sampleOrder({DateTime? at, DeliveryMethod delivery = DeliveryMethod.standard}) => Order.fromCart(
      [const CartItem(bag, 2), const CartItem(shoe, 1)],
      customerName: ' Бат ',
      phone: '99112233',
      address: 'БЗД, 26-р хороо, 15-р байр',
      delivery: delivery,
      now: at ?? DateTime(2026, 11, 1, 10),
    );

// NoIsolate — SQLite нэг isolate-д ажиллана; widget тестийн fake async-тай нийцнэ.
Future<Database> memoryDb() => openAppDatabase(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);

extension on BuildContext {
  CartProvider readCart() => read<CartProvider>();
}

const userJson = {'id': 1, 'username': 'emilys', 'email': 'emily@x.com', 'firstName': 'Emily', 'lastName': 'Johnson'};

http.Response json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

/// dummyjson-ийн /auth болон /products-ийг дуурайна.
final mockClient = MockClient((request) async {
  final path = request.url.path;
  if (path == '/auth/login') {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    return body['password'] == 'emilyspass'
        ? json({...userJson, 'accessToken': 'token-123'})
        : json({'message': 'Invalid credentials'}, 400);
  }
  if (path == '/auth/me') {
    return request.headers['Authorization'] == 'Bearer token-123'
        ? json(userJson)
        : json({'message': 'Invalid/Expired Token!'}, 401);
  }
  if (path == '/products/category-list') return json(<String>[]);
  if (path.startsWith('/products')) return json({'products': [], 'total': 0, 'skip': 0, 'limit': 20});
  return json({'message': 'not found'}, 404);
});

AuthRepository authRepo() => AuthRepository(ApiClient(client: mockClient));

void main() {
  setUpAll(sqfliteFfiInit);

  group('1. Order модель', () {
    test('1.1 Order.fromCart — мөрүүд, хөнгөлөлттэй үнэ', () {
      final order = sampleOrder();
      expect(order.items.length, 2);
      expect(order.items.first.price, 45.0); // 50 − 10%
      expect(order.items.first.subtotal, 90.0);
      expect(order.itemCount, 3);
      expect(order.customerName, 'Бат');
      expect(order.status, OrderStatus.pending);
      expect(order.id, isNull);
    });

    test('1.2 нийт дүн = бараа + хүргэлт', () {
      expect(sampleOrder().itemsTotal, 110.0);
      expect(sampleOrder().total, 110.0 + DeliveryMethod.standard.fee);
      expect(sampleOrder(delivery: DeliveryMethod.express).total, 110.0 + DeliveryMethod.express.fee);
      expect(DeliveryMethod.express.fee, greaterThan(DeliveryMethod.standard.fee));
    });

    test('1.3 toMap — хүснэгтийн баганын нэр, enum → name', () {
      final map = sampleOrder().toMap();
      expect(map['status'], 'pending');
      expect(map['delivery'], 'standard');
      expect(map['customer_name'], 'Бат');
      expect(map['created_at'], '2026-11-01T10:00:00.000');
      expect(map.containsKey('id'), isFalse);
      expect(sampleOrder().items.first.toMap(7)['order_id'], 7);
    });

    test('1.4 fromMap — toMap-ийн эсрэг', () {
      final original = sampleOrder();
      final restored = Order.fromMap({...original.toMap(), 'id': 3}, original.items);
      expect(restored.id, 3);
      expect(restored.createdAt, original.createdAt);
      expect(restored.delivery, original.delivery);
      expect(restored.status, OrderStatus.pending);
      final item = OrderItem.fromMap(original.items.first.toMap(3));
      expect(item.title, 'Bag');
      expect(item.quantity, 2);
    });
  });

  group('2. OrderDao (SQLite)', () {
    late Database db;
    late OrderDao dao;

    setUp(() async {
      db = await memoryDb();
      dao = OrderDao(db);
    });
    tearDown(() => db.close());

    test('2.1 orders, order_items хүснэгт үүссэн', () async {
      final tables = await db.query('sqlite_master', where: 'type = ?', whereArgs: ['table']);
      final names = tables.map((t) => t['name']).toSet();
      expect(names, containsAll(['orders', 'order_items']));
    });

    test('2.2 insert → id, мөрүүд order_items-д', () async {
      final id = await dao.insert(sampleOrder());
      expect(id, greaterThan(0));
      final items = await db.query('order_items', where: 'order_id = ?', whereArgs: [id]);
      expect(items.length, 2);
    });

    test('2.3 getById — бүх талбар ба мөрүүд сэргэнэ', () async {
      final id = await dao.insert(sampleOrder());
      final order = await dao.getById(id);
      expect(order, isNotNull);
      expect(order!.id, id);
      expect(order.phone, '99112233');
      expect(order.items.map((i) => i.title), ['Bag', 'Shoe']);
      expect(order.total, sampleOrder().total);
      expect(await dao.getById(999), isNull);
    });

    test('2.4 getAll — шинэ нь эхэндээ', () async {
      await dao.insert(sampleOrder(at: DateTime(2026, 10, 1)));
      await dao.insert(sampleOrder(at: DateTime(2026, 11, 1)));
      await dao.insert(sampleOrder(at: DateTime(2026, 10, 15)));
      final all = await dao.getAll();
      expect(all.map((o) => o.createdAt.month * 100 + o.createdAt.day), [1101, 1015, 1001]);
      expect(all.every((o) => o.items.length == 2), isTrue);
    });

    test('2.5 updateStatus', () async {
      final id = await dao.insert(sampleOrder());
      expect(await dao.updateStatus(id, OrderStatus.shipped), 1);
      expect((await dao.getById(id))!.status, OrderStatus.shipped);
      expect(await dao.updateStatus(999, OrderStatus.paid), 0);
    });

    test('2.6 delete — мөрүүд хамт устна (CASCADE)', () async {
      final id = await dao.insert(sampleOrder());
      expect(await dao.delete(id), 1);
      expect(await dao.getAll(), isEmpty);
      expect(await db.query('order_items'), isEmpty);
    });
  });

  group('3. shared_preferences', () {
    test('3.1 SettingsProvider — хадгалсан theme-ийг уншина', () async {
      SharedPreferences.setMockInitialValues({SettingsProvider.themeKey: 'dark'});
      final settings = SettingsProvider(await SharedPreferences.getInstance());
      expect(settings.isDark, isTrue);
    });

    test('3.2 SettingsProvider — setDarkMode хадгална', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      SettingsProvider(prefs).setDarkMode(true);
      await Future<void>.delayed(Duration.zero);
      expect(prefs.getString(SettingsProvider.themeKey), 'dark');
      expect(SettingsProvider(prefs).themeMode, ThemeMode.dark);
    });

    test('3.3 FavoritesProvider — toggle хадгалж, шинэ instance сэргээнэ', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      FavoritesProvider(prefs)
        ..toggle(bag)
        ..toggle(shoe)
        ..toggle(bag);
      await Future<void>.delayed(Duration.zero);
      final restored = FavoritesProvider(prefs);
      expect(restored.items.map((p) => p.title), ['Shoe']);
      expect(restored.isFavorite(shoe.id), isTrue);
    });

    test('3.4 Favorites — Product бүтнээрээ (JSON) хадгалагдана', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      FavoritesProvider(prefs).toggle(bag);
      await Future<void>.delayed(Duration.zero);
      final saved = prefs.getStringList(FavoritesProvider.storageKey)!;
      final json = jsonDecode(saved.single) as Map<String, dynamic>;
      expect(json['title'], 'Bag');
      expect(json['price'], 50);
      expect(FavoritesProvider(prefs).items.single.discountedPrice, 45.0);
    });
  });

  group('4. Токен ба auto-login', () {
    test('4.1 login → токен storage-д бичигдэнэ', () async {
      final storage = MemoryTokenStorage();
      final auth = AuthProvider(authRepo(), storage: storage);
      expect(await auth.login('emilys', 'emilyspass'), isTrue);
      expect(await storage.read(), 'token-123');
    });

    test('4.2 restore — хүчинтэй токеноор автоматаар нэвтэрнэ', () async {
      final auth = AuthProvider(authRepo(), storage: MemoryTokenStorage('token-123'));
      await auth.restore();
      expect(auth.isLoggedIn, isTrue);
      expect(auth.user?.fullName, 'Emily Johnson');
      expect(auth.isRestoring, isFalse);
    });

    test('4.3 restore — хүчингүй токен (401) устгагдана', () async {
      final storage = MemoryTokenStorage('expired');
      final auth = AuthProvider(authRepo(), storage: storage);
      await auth.restore();
      expect(auth.isLoggedIn, isFalse);
      expect(await storage.read(), isNull);
      final empty = AuthProvider(authRepo(), storage: MemoryTokenStorage());
      await empty.restore();
      expect(empty.isLoggedIn, isFalse);
    });

    test('4.4 restore — сүлжээгүй үед токен үлдэнэ', () async {
      final offline = AuthRepository(ApiClient(client: MockClient((_) async => throw http.ClientException('offline'))));
      final storage = MemoryTokenStorage('token-123');
      final auth = AuthProvider(offline, storage: storage);
      await auth.restore();
      expect(auth.isLoggedIn, isFalse);
      expect(await storage.read(), 'token-123', reason: 'дараа дахин оролдоно');
    });

    test('4.5 logout → storage цэвэрлэгдэнэ', () async {
      final storage = MemoryTokenStorage();
      final auth = AuthProvider(authRepo(), storage: storage);
      await auth.login('emilys', 'emilyspass');
      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
      expect(await storage.read(), isNull);
    });
  });

  group('5. Захиалгын форм ба түүх', () {
    test('5.1 validateName, validatePhone, validateAddress', () {
      expect(validateName(''), isNotNull);
      expect(validateName('Бат'), isNull);
      expect(validatePhone(''), isNotNull);
      expect(validatePhone('9911223'), isNotNull);
      expect(validatePhone('991122334'), isNotNull);
      expect(validatePhone('12345678'), isNotNull);
      expect(validatePhone('99112233'), isNull);
      expect(validatePhone('8811 2233'), isNull);
      expect(validateAddress('БЗД'), isNotNull);
      expect(validateAddress('БЗД, 26-р хороо, 15-р байр'), isNull);
    });

    test('5.2 OrdersProvider.place ба cancel', () async {
      final db = await memoryDb();
      addTearDown(db.close);
      final orders = OrdersProvider(OrderDao(db));
      final placed = await orders.place(sampleOrder());
      expect(placed.id, isNotNull);
      expect(orders.orders.length, 1);
      expect(await orders.cancel(placed.id!), isTrue);
      expect(orders.orders.single.status, OrderStatus.cancelled);
      expect(await orders.cancel(placed.id!), isFalse, reason: 'цуцлагдсаныг дахин цуцлахгүй');
    });

    // ---- бүтэн апп ----------------------------------------------------------
    Future<Database> pumpShopLite(WidgetTester tester, {String? token}) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = await memoryDb();
      addTearDown(db.close);
      await tester.pumpWidget(ShopLiteApp(
        prefs: prefs,
        database: db,
        httpClient: mockClient,
        tokenStorage: MemoryTokenStorage(token),
      ));
      await tester.pumpAndSettle();
      return db;
    }

    Future<void> openCheckout(WidgetTester tester) async {
      // Каталог хоосон (mock) тул сагсанд шууд нэмнэ.
      final context = tester.element(find.byType(Navigator).first);
      context.readCart().add(bag, quantity: 2);
      await tester.pump();
      await tester.tap(find.text('Сагс').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cart-checkout')));
      await tester.pumpAndSettle();
    }

    testWidgets('5.3 нэвтрээгүй бол /checkout → /login руу redirect', (tester) async {
      await pumpShopLite(tester);
      await openCheckout(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(CheckoutScreen), findsNothing);
    });

    testWidgets('5.4 хоосон / буруу форм илгээхэд алдаа харуулна', (tester) async {
      await pumpShopLite(tester, token: 'token-123');
      await openCheckout(tester);
      expect(find.byType(CheckoutScreen), findsOneWidget);
      expect(find.text('Emily Johnson'), findsOneWidget, reason: 'нэрийг хэрэглэгчийн нэрээр бөглөнө');
      await tester.enterText(find.byKey(const Key('checkout-phone')), '1234');
      await tester.tap(find.byKey(const Key('checkout-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Утасны дугаар 8 оронтой байна'), findsOneWidget);
      expect(find.text('Хаягаа оруулна уу'), findsOneWidget);
    });

    testWidgets('5.5 зөв форм → SQLite-д хадгалж, сагс хоосорч, /orders харагдана', (tester) async {
      final db = await pumpShopLite(tester, token: 'token-123');
      await openCheckout(tester);
      await tester.enterText(find.byKey(const Key('checkout-phone')), '99112233');
      await tester.enterText(find.byKey(const Key('checkout-address')), 'БЗД, 26-р хороо, 15-р байр');
      await tester.tap(find.text(DeliveryMethod.express.label));
      await tester.pump();
      await tester.tap(find.byKey(const Key('checkout-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(OrdersScreen), findsOneWidget);
      expect(find.textContaining('Захиалга #1'), findsWidgets);
      final rows = await OrderDao(db).getAll();
      expect(rows.single.delivery, DeliveryMethod.express);
      expect(rows.single.items.single.quantity, 2);
      final context = tester.element(find.byType(OrdersScreen));
      expect(context.readCart().isEmpty, isTrue);
    });

    testWidgets('5.6 /orders: түүх ба "Цуцлах"', (tester) async {
      final db = await pumpShopLite(tester, token: 'token-123');
      await OrderDao(db).insert(sampleOrder());
      final context = tester.element(find.byType(Navigator).first);
      await context.read<OrdersProvider>().load();
      await tester.tap(find.text('Профайл').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Миний захиалгууд'));
      await tester.pumpAndSettle();
      expect(find.text(OrderStatus.pending.label), findsOneWidget);
      await tester.tap(find.textContaining('Захиалга #'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Цуцлах'));
      await tester.pumpAndSettle();
      expect(find.text(OrderStatus.cancelled.label), findsOneWidget);
      expect((await OrderDao(db).getAll()).single.status, OrderStatus.cancelled);
    });
  });
}
