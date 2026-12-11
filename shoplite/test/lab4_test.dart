// Лаборатори 4 — автомат тест (25). Ажиллуулах: flutter test test/lab4_test.dart
// Бодит сүлжээ ашиглахгүй: http.Client-ийн оронд MockClient хариу өгнө.
// Тестийг ӨӨРЧЛӨХГҮЙ байна уу.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/core/router.dart';
import 'package:shoplite/core/validators.dart';
import 'package:shoplite/data/api_client.dart';
import 'package:shoplite/data/auth_repository.dart';
import 'package:shoplite/data/product_repository.dart';
import 'package:shoplite/models/product_page.dart';
import 'package:shoplite/models/user.dart';
import 'package:shoplite/providers/auth_provider.dart';
import 'package:shoplite/providers/cart_provider.dart';
import 'package:shoplite/providers/catalog_provider.dart';
import 'package:shoplite/providers/favorites_provider.dart';
import 'package:shoplite/providers/settings_provider.dart';
import 'package:shoplite/screens/product_detail_screen.dart';
import 'package:shoplite/widgets/product_card.dart';

// ---- туршилтын өгөгдөл -----------------------------------------------------
Map<String, dynamic> productJson(int id, {String category = 'beauty'}) => {
      'id': id,
      'title': 'Product $id',
      'description': 'Description $id',
      'price': 10 + id,
      'discountPercentage': 5,
      'rating': 4.5,
      'stock': 10,
      'category': category,
      'thumbnail': '',
    };

/// /products?limit&skip хариуг [total] ширхэг бараанаас хуудаслан үүсгэнэ.
Map<String, dynamic> pageJson(int skip, int limit, int total, {String category = 'beauty'}) {
  final end = (skip + limit).clamp(0, total);
  return {
    'products': [for (var i = skip; i < end; i++) productJson(i + 1, category: category)],
    'total': total,
    'skip': skip,
    'limit': limit,
  };
}

const userJson = {
  'id': 1,
  'username': 'emilys',
  'email': 'emily.johnson@x.dummyjson.com',
  'firstName': 'Emily',
  'lastName': 'Johnson',
  'image': '',
};

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// dummyjson.com-ийг дуурайх MockClient. [requests]-д ирсэн хүсэлтүүд хадгалагдана.
class FakeServer {
  FakeServer({this.total = 45, this.failProducts = false});

  final int total;
  bool failProducts;
  final requests = <http.Request>[];

  late final client = MockClient((request) async {
    requests.add(request);
    final uri = request.url;
    final q = uri.queryParameters;
    final limit = int.tryParse(q['limit'] ?? '') ?? 30;
    final skip = int.tryParse(q['skip'] ?? '') ?? 0;
    switch (uri.path) {
      case '/products/category-list':
        return jsonResponse(['beauty', 'laptops']);
      case '/products' when failProducts:
        return jsonResponse({'message': 'Server error'}, 500);
      case '/products':
        return jsonResponse(pageJson(skip, limit, total));
      case '/products/search':
        return jsonResponse(pageJson(skip, limit, 3));
      case final p when p.startsWith('/products/category/'):
        return jsonResponse(pageJson(skip, limit, 5, category: p.split('/').last));
      case final p when p.startsWith('/products/'):
        final id = int.parse(p.split('/').last);
        return id > 1000
            ? jsonResponse({'message': "Product with id '$id' not found"}, 404)
            : jsonResponse(productJson(id));
      case '/auth/login':
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['username'] == 'emilys' && body['password'] == 'emilyspass') {
          return jsonResponse({...userJson, 'accessToken': 'token-123', 'refreshToken': 'r'});
        }
        return jsonResponse({'message': 'Invalid credentials'}, 400);
      case '/auth/me':
        return request.headers['Authorization'] == 'Bearer token-123'
            ? jsonResponse(userJson)
            : jsonResponse({'message': 'Invalid/Expired Token!'}, 401);
    }
    return jsonResponse({'message': 'not found'}, 404);
  });

  ApiClient get api => ApiClient(client: client, baseUrl: 'https://dummyjson.com');
  List<Uri> get urls => [for (final r in requests) r.url];
}

Widget appWith(FakeServer server, {String location = '/'}) {
  final api = server.api;
  final router = createRouter(initialLocation: location);
  return MultiProvider(
    providers: [
      Provider(create: (_) => ProductRepository(api)),
      Provider(create: (_) => AuthRepository(api)),
      ChangeNotifierProvider(
          create: (c) => CatalogProvider(c.read<ProductRepository>(), debounce: Duration.zero)..loadInitial()),
      ChangeNotifierProvider(create: (c) => AuthProvider(c.read<AuthRepository>())),
      ChangeNotifierProvider(create: (_) => CartProvider()),
      ChangeNotifierProvider(create: (_) => FavoritesProvider()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

Future<void> setSize(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('1. Модель', () {
    test('1.1 User.fromJson, fullName', () {
      final u = User.fromJson(userJson);
      expect(u.id, 1);
      expect(u.username, 'emilys');
      expect(u.fullName, 'Emily Johnson');
      expect(User.fromJson({'id': 2, 'username': 'bob'}).fullName, 'bob');
    });

    test('1.2 ProductPage.fromJson, hasMore', () {
      final page = ProductPage.fromJson(pageJson(0, 20, 45));
      expect(page.products.length, 20);
      expect(page.products.first.title, 'Product 1');
      expect(page.total, 45);
      expect(page.hasMore, isTrue);
      expect(ProductPage.fromJson(pageJson(40, 20, 45)).hasMore, isFalse);
      expect(ProductPage.fromJson(pageJson(0, 20, 0)).hasMore, isFalse);
    });
  });

  group('2. ProductRepository', () {
    test('2.1 fetchProducts → GET /products?limit=&skip=', () async {
      final server = FakeServer();
      final page = await ProductRepository(server.api).fetchProducts(limit: 10, skip: 20);
      final url = server.urls.single;
      expect(url.path, '/products');
      expect(url.queryParameters, {'limit': '10', 'skip': '20'});
      expect(page.products.first.id, 21);
    });

    test('2.2 fetchProducts(category) → /products/category/{slug}', () async {
      final server = FakeServer();
      final page = await ProductRepository(server.api).fetchProducts(category: 'laptops');
      expect(server.urls.single.path, '/products/category/laptops');
      expect(page.products.every((p) => p.category == 'laptops'), isTrue);
    });

    test('2.3 search → /products/search?q=', () async {
      final server = FakeServer();
      await ProductRepository(server.api).search('red phone');
      final url = server.urls.single;
      expect(url.path, '/products/search');
      expect(url.queryParameters['q'], 'red phone');
    });

    test('2.4 fetchCategories → List<String>', () async {
      final server = FakeServer();
      expect(await ProductRepository(server.api).fetchCategories(), ['beauty', 'laptops']);
    });

    test('2.5 fetchProduct(id); 404 → ApiException(statusCode: 404)', () async {
      final repo = ProductRepository(FakeServer().api);
      expect((await repo.fetchProduct(7)).title, 'Product 7');
      await expectLater(
        repo.fetchProduct(5000),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );
    });

    test('2.6 500 → ApiException, серверийн мессежтэй', () async {
      final repo = ProductRepository(FakeServer(failProducts: true).api);
      await expectLater(
        repo.fetchProducts(),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 500)
            .having((e) => e.message, 'message', 'Server error')),
      );
    });

    test('2.7 сүлжээгүй / timeout → ApiException', () async {
      final offline = ApiClient(client: MockClient((_) async => throw http.ClientException('offline')));
      await expectLater(ProductRepository(offline).fetchProducts(), throwsA(isA<ApiException>()));
      final slow = ApiClient(
        client: MockClient((_) => Future.delayed(const Duration(seconds: 2), () => jsonResponse({}))),
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(ProductRepository(slow).fetchProducts(), throwsA(isA<ApiException>()));
    });
  });

  group('3. AuthRepository', () {
    test('3.1 login → POST /auth/login, JSON body', () async {
      final server = FakeServer();
      final session = await AuthRepository(server.api).login('emilys', 'emilyspass');
      final req = server.requests.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/auth/login');
      expect(req.headers['Content-Type'], startsWith('application/json'));
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['username'], 'emilys');
      expect(body['password'], 'emilyspass');
      expect(session.token, 'token-123');
      expect(session.user.fullName, 'Emily Johnson');
    });

    test('3.2 буруу нууц үг → ApiException(400)', () async {
      await expectLater(
        AuthRepository(FakeServer().api).login('emilys', 'wrong!!'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400)),
      );
    });

    test('3.3 me → Authorization: Bearer токен', () async {
      final server = FakeServer();
      final user = await AuthRepository(server.api).me('token-123');
      expect(server.requests.single.headers['Authorization'], 'Bearer token-123');
      expect(user.username, 'emilys');
    });

    test('3.4 AuthProvider.login — амжилттай ба алдаатай', () async {
      final auth = AuthProvider(AuthRepository(FakeServer().api));
      expect(await auth.login('emilys', 'wrong!!'), isFalse);
      expect(auth.isLoggedIn, isFalse);
      expect(auth.error, isNotNull);
      expect(await auth.login('emilys', 'emilyspass'), isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.token, 'token-123');
      expect(auth.user?.username, 'emilys');
      expect(auth.error, isNull);
      auth.logout();
      expect(auth.isLoggedIn, isFalse);
      expect(auth.user, isNull);
    });
  });

  group('4. Validators', () {
    test('4.1 validateUsername', () {
      expect(validateUsername(null), isNotNull);
      expect(validateUsername('   '), isNotNull);
      expect(validateUsername('ab'), isNotNull);
      expect(validateUsername('emilys'), isNull);
    });

    test('4.2 validatePassword', () {
      expect(validatePassword(''), isNotNull);
      expect(validatePassword('12345'), isNotNull);
      expect(validatePassword('emilyspass'), isNull);
    });
  });

  group('5. CatalogProvider', () {
    test('5.1 loadInitial → эхний хуудас ба ангиллууд', () async {
      final catalog = CatalogProvider(ProductRepository(FakeServer().api), pageSize: 20);
      await catalog.loadInitial();
      expect(catalog.products.length, 20);
      expect(catalog.categories, ['beauty', 'laptops']);
      expect(catalog.isLoading, isFalse);
      expect(catalog.hasMore, isTrue);
      expect(catalog.error, isNull);
    });

    test('5.2 loadMore → skip-ээр дараагийн хуудас, төгсгөлд зогсоно', () async {
      final server = FakeServer(total: 45);
      final catalog = CatalogProvider(ProductRepository(server.api), pageSize: 20);
      await catalog.refresh();
      await catalog.loadMore();
      expect(catalog.products.length, 40);
      expect(server.urls.last.queryParameters['skip'], '20');
      await catalog.loadMore();
      expect(catalog.products.length, 45);
      expect(catalog.hasMore, isFalse);
      final count = server.requests.length;
      await catalog.loadMore();
      expect(server.requests.length, count, reason: 'hasMore == false үед хүсэлт илгээхгүй');
    });

    test('5.3 давхар loadMore нэг л хүсэлт илгээнэ', () async {
      final server = FakeServer(total: 100);
      final catalog = CatalogProvider(ProductRepository(server.api), pageSize: 20);
      await catalog.refresh();
      final before = server.requests.length;
      await Future.wait([catalog.loadMore(), catalog.loadMore()]);
      expect(server.requests.length, before + 1);
      expect(catalog.products.length, 40);
    });

    test('5.4 алдаа → error; refresh-ээр сэргэнэ', () async {
      final server = FakeServer(failProducts: true);
      final catalog = CatalogProvider(ProductRepository(server.api));
      await catalog.refresh();
      expect(catalog.error, isNotNull);
      expect(catalog.products, isEmpty);
      server.failProducts = false;
      await catalog.refresh();
      expect(catalog.error, isNull);
      expect(catalog.products, isNotEmpty);
    });

    test('5.5 setCategory ба setQuery (debounce)', () async {
      final server = FakeServer();
      final catalog = CatalogProvider(ProductRepository(server.api), debounce: const Duration(milliseconds: 30));
      await catalog.setCategory('laptops');
      expect(server.urls.last.path, '/products/category/laptops');
      expect(catalog.category, 'laptops');
      final before = server.requests.length;
      catalog
        ..setQuery('p')
        ..setQuery('ph')
        ..setQuery('phone');
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(server.requests.length, before + 1, reason: 'debounce: зөвхөн сүүлийн үгээр нэг хүсэлт');
      expect(server.urls.last.path, '/products/search');
      expect(server.urls.last.queryParameters['q'], 'phone');
      expect(catalog.products.length, 3);
    });
  });

  group('6. Дэлгэц', () {
    testWidgets('6.1 Нэвтрэх форм: хоосон илгээвэл validation алдаа', (tester) async {
      await setSize(tester);
      final server = FakeServer();
      await tester.pumpWidget(appWith(server, location: '/login'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Нэвтрэх нэрээ оруулна уу'), findsOneWidget);
      expect(find.text('Нууц үгээ оруулна уу'), findsOneWidget);
      expect(server.requests.where((r) => r.url.path == '/auth/login'), isEmpty);
    });

    testWidgets('6.2 буруу нууц үг → алдааны мессеж, /login дээр үлдэнэ', (tester) async {
      await setSize(tester);
      await tester.pumpWidget(appWith(FakeServer(), location: '/login'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('login-username')), 'emilys');
      await tester.enterText(find.byKey(const Key('login-password')), 'wrongpass');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-error')), findsOneWidget);
      expect(find.byKey(const Key('login-submit')), findsOneWidget);
    });

    testWidgets('6.3 зөв нэвтрэхэд Профайлд нэр харагдана', (tester) async {
      await setSize(tester);
      await tester.pumpWidget(appWith(FakeServer(), location: '/login'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('login-username')), 'emilys');
      await tester.enterText(find.byKey(const Key('login-password')), 'emilyspass');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Emily Johnson'), findsOneWidget);
      expect(find.text('Гарах'), findsOneWidget);
    });

    testWidgets('6.4 Каталог: API алдаа → "Дахин оролдох" → grid', (tester) async {
      await setSize(tester);
      final server = FakeServer(failProducts: true);
      await tester.pumpWidget(appWith(server, location: '/catalog'));
      await tester.pumpAndSettle();
      expect(find.text('Дахин оролдох'), findsOneWidget);
      server.failProducts = false;
      await tester.tap(find.text('Дахин оролдох'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductCard), findsWidgets);
      expect(find.text('Product 1'), findsOneWidget);
    });

    testWidgets('6.5 /product/:id API-гаас ачаалж харуулна; 404 → "Бараа олдсонгүй"', (tester) async {
      await setSize(tester);
      await tester.pumpWidget(appWith(FakeServer(), location: '/product/7'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailScreen), findsOneWidget);
      expect(find.text('Description 7'), findsOneWidget);

      await tester.pumpWidget(appWith(FakeServer(), location: '/product/5000'));
      await tester.pumpAndSettle();
      expect(find.text('Бараа олдсонгүй'), findsOneWidget);
    });
  });
}
