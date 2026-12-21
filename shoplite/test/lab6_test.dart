// Лаборатори 6 — автомат тест (27). Ажиллуулах: flutter test test/lab6_test.dart
// Firebase-гүй ажиллана: Auth → MockFirebaseAuth (firebase_auth_mocks),
// Firestore → FakeFirebaseFirestore (fake_cloud_firestore), FCM → FakePush.
// Тестийг ӨӨРЧЛӨХГҮЙ байна уу.

import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shoplite/app.dart';
import 'package:shoplite/core/validators.dart';
import 'package:shoplite/data/firebase/cloud_auth_repository.dart';
import 'package:shoplite/data/firebase/favorites_cloud_repository.dart';
import 'package:shoplite/data/firebase/order_cloud_repository.dart';
import 'package:shoplite/data/firebase/push_messaging.dart';
import 'package:shoplite/data/local/app_database.dart';
import 'package:shoplite/data/local/token_storage.dart';
import 'package:shoplite/models/cart.dart';
import 'package:shoplite/models/cloud_user.dart';
import 'package:shoplite/models/order.dart';
import 'package:shoplite/models/order_status.dart';
import 'package:shoplite/models/product.dart';
import 'package:shoplite/providers/auth_provider.dart';
import 'package:shoplite/providers/cart_provider.dart';
import 'package:shoplite/providers/cloud_auth_provider.dart';
import 'package:shoplite/providers/cloud_orders_provider.dart';
import 'package:shoplite/providers/favorites_provider.dart';
import 'package:shoplite/providers/push_provider.dart';
import 'package:shoplite/screens/account_screen.dart';
import 'package:shoplite/screens/login_screen.dart';
import 'package:shoplite/screens/orders_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const bag = Product(id: 1, title: 'Bag', price: 50, discountPercentage: 10, stock: 5);
const shoe = Product(id: 2, title: 'Shoe', price: 20, stock: 10);

Order sampleOrder({DateTime? at, int? id}) => Order.fromCart(
  [const CartItem(bag, 2), const CartItem(shoe, 1)],
  customerName: 'Бат',
  phone: '99112233',
  address: 'БЗД, 26-р хороо, 15-р байр',
  delivery: DeliveryMethod.express,
  now: at ?? DateTime(2026, 12, 1, 10),
).copyWith(id: id);

CollectionReference<Map<String, dynamic>> ordersOf(FirebaseFirestore db, String uid) =>
    db.collection('users').doc(uid).collection('orders');

/// Хуурамч FCM: stream-үүдийг тест өөрөө удирдана.
class FakePush implements PushMessaging {
  FakePush({this.token = 'fcm-token-1', this.granted = true, this.initial});

  String? token;
  bool granted;
  PushMessage? initial;
  final refresh = StreamController<String>.broadcast();
  final messages = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  @override
  Future<bool> requestPermission() async => granted;
  @override
  Future<String?> getToken() async => token;
  @override
  Stream<String> get onTokenRefresh => refresh.stream;
  @override
  Stream<PushMessage> get onMessage => messages.stream;
  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;
  @override
  Future<PushMessage?> getInitialMessage() async => initial;
}

http.Response json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

final mockClient = MockClient((request) async {
  final path = request.url.path;
  if (path == '/auth/me') {
    return json({'id': 1, 'username': 'emilys', 'email': 'emily@x.com', 'firstName': 'Emily', 'lastName': 'Johnson'});
  }
  if (path == '/products/category-list') return json(<String>[]);
  if (path.startsWith('/products')) return json({'products': [], 'total': 0, 'skip': 0, 'limit': 20});
  return json({'message': 'not found'}, 404);
});

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  setUpAll(sqfliteFfiInit);

  group('1. Firestore модель', () {
    test('1.1 Order.toFirestore — Timestamp, enum → name, items массив', () {
      final data = sampleOrder(id: 4).toFirestore();
      expect(data['createdAt'], isA<Timestamp>());
      expect((data['createdAt'] as Timestamp).toDate(), DateTime(2026, 12, 1, 10));
      expect(data['status'], 'pending');
      expect(data['delivery'], 'express');
      expect(data['localId'], 4);
      expect(data['total'], 110.0 + DeliveryMethod.express.fee);
      expect(data['itemCount'], 3);
      final items = data['items'] as List;
      expect(items.length, 2);
      expect(items.first, {'productId': 1, 'title': 'Bag', 'price': 45.0, 'quantity': 2});
    });

    test('1.2 Order.fromFirestore — toFirestore-ийн эсрэг, remoteId', () {
      final original = sampleOrder(id: 4);
      final restored = Order.fromFirestore('abc', original.toFirestore());
      expect(restored.remoteId, 'abc');
      expect(restored.id, 4);
      expect(restored.createdAt, original.createdAt);
      expect(restored.delivery, DeliveryMethod.express);
      expect(restored.status, OrderStatus.pending);
      expect(restored.items.first.title, 'Bag');
      expect(restored.items.last.quantity, 1);
      expect(restored.total, original.total);
    });

    test('1.3 cloudKey — тогтмол, захиалга бүрт өөр', () {
      final a = sampleOrder(id: 1);
      expect(a.cloudKey, sampleOrder(id: 1).cloudKey);
      expect(a.cloudKey, isNot(sampleOrder(id: 2).cloudKey));
      expect(a.cloudKey, isNot(sampleOrder(id: 1, at: DateTime(2026, 12, 2)).cloudKey));
      expect(a.cloudKey.contains('/'), isFalse, reason: 'Firestore id-д "/" байж болохгүй');
    });

    test('1.4 validateEmail, CloudUser.label', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('bat'), isNotNull);
      expect(validateEmail('bat@mail'), isNotNull);
      expect(validateEmail('bat @mail.mn'), isNotNull);
      expect(validateEmail(' bat@mail.mn '), isNull);
      expect(const CloudUser(uid: 'u', email: 'bat@mail.mn', displayName: 'Бат').label, 'Бат');
      expect(const CloudUser(uid: 'u', email: 'bat@mail.mn').label, 'bat');
    });
  });

  group('2. Firebase Auth', () {
    test('2.1 register — бүртгэл үүсгэж, нэрийг хадгална', () async {
      final auth = MockFirebaseAuth();
      final repo = CloudAuthRepository(auth);
      final user = await repo.register(' Бат ', 'bat@mail.mn', 'secret1');
      expect(user.email, 'bat@mail.mn');
      expect(user.displayName, 'Бат');
      expect(repo.currentUser?.uid, user.uid);
      expect(auth.currentUser?.displayName, 'Бат');
    });

    test('2.2 signIn / signOut, userChanges stream', () async {
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'u1', email: 'bat@mail.mn', displayName: 'Бат'),
      );
      final repo = CloudAuthRepository(auth);
      final events = <String?>[];
      final sub = repo.userChanges().listen((u) => events.add(u?.uid));
      addTearDown(sub.cancel);
      final user = await repo.signIn('bat@mail.mn', 'secret1');
      expect(user.uid, 'u1');
      await repo.signOut();
      await flush();
      expect(repo.currentUser, isNull);
      expect(events, containsAllInOrder(['u1', null]));
    });

    test('2.3 authErrorMessage — кодыг монгол мессеж болгоно', () {
      expect(authErrorMessage('invalid-credential'), 'И-мэйл эсвэл нууц үг буруу');
      expect(authErrorMessage('wrong-password'), authErrorMessage('user-not-found'));
      expect(authErrorMessage('email-already-in-use'), contains('бүртгэл үүссэн'));
      expect(authErrorMessage('weak-password'), contains('6'));
      expect(authErrorMessage('network-request-failed'), contains('Интернэт'));
      expect(authErrorMessage('something-new'), contains('something-new'));
    });

    test('2.4 FirebaseAuthException → CloudAuthException', () async {
      final auth = MockFirebaseAuth();
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      final repo = CloudAuthRepository(auth);
      await expectLater(
        repo.signIn('bat@mail.mn', 'wrong'),
        throwsA(
          isA<CloudAuthException>()
              .having((e) => e.code, 'code', 'invalid-credential')
              .having((e) => e.message, 'message', 'И-мэйл эсвэл нууц үг буруу'),
        ),
      );
    });

    test('2.5 CloudAuthProvider — isAvailable, signIn, error, signOut', () async {
      expect(CloudAuthProvider(null).isAvailable, isFalse);
      expect(await CloudAuthProvider(null).signIn('a@b.mn', 'secret1'), isFalse);

      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'u1', email: 'bat@mail.mn'),
      );
      final provider = CloudAuthProvider(CloudAuthRepository(auth));
      addTearDown(provider.dispose);
      expect(provider.isAvailable, isTrue);
      expect(provider.isSignedIn, isFalse);
      expect(await provider.signIn('bat@mail.mn', 'secret1'), isTrue);
      expect(provider.uid, 'u1');
      expect(provider.isLoading, isFalse);
      await provider.signOut();
      expect(provider.isSignedIn, isFalse);

      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'too-many-requests'));
      expect(await provider.signIn('bat@mail.mn', 'x'), isFalse);
      expect(provider.error, authErrorMessage('too-many-requests'));
    });
  });

  group('3. Firestore захиалга', () {
    test('3.1 upload → users/{uid}/orders/{cloudKey}', () async {
      final db = FakeFirebaseFirestore();
      final repo = OrderCloudRepository(db);
      final order = sampleOrder(id: 1);
      final id = await repo.upload('u1', order);
      expect(id, order.cloudKey);
      final doc = await ordersOf(db, 'u1').doc(order.cloudKey).get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['customerName'], 'Бат');
      expect(doc.data()!['status'], 'pending');
    });

    test('3.2 дахин upload / uploadAll — давхардахгүй', () async {
      final db = FakeFirebaseFirestore();
      final repo = OrderCloudRepository(db);
      await repo.upload('u1', sampleOrder(id: 1));
      await repo.upload('u1', sampleOrder(id: 1));
      expect((await ordersOf(db, 'u1').get()).size, 1);
      final count = await repo.uploadAll('u1', [sampleOrder(id: 1), sampleOrder(id: 2), sampleOrder(id: 3)]);
      expect(count, 3);
      expect((await ordersOf(db, 'u1').get()).size, 3);
      expect(await repo.uploadAll('u1', []), 0);
    });

    test('3.3 watch — шинэ нь эхэндээ, хэрэглэгч бүр тусдаа', () async {
      final db = FakeFirebaseFirestore();
      final repo = OrderCloudRepository(db);
      await repo.upload('u1', sampleOrder(id: 1, at: DateTime(2026, 12, 1)));
      await repo.upload('u1', sampleOrder(id: 2, at: DateTime(2026, 12, 3)));
      await repo.upload('u2', sampleOrder(id: 1, at: DateTime(2026, 12, 2)));
      final list = await repo.watch('u1').first;
      expect(list.map((o) => o.id), [2, 1]);
      expect(list.every((o) => o.remoteId != null), isTrue);
      expect((await repo.watch('u2').first).length, 1);
      expect(await repo.watch('nobody').first, isEmpty);
    });

    test('3.4 updateStatus', () async {
      final db = FakeFirebaseFirestore();
      final repo = OrderCloudRepository(db);
      final id = await repo.upload('u1', sampleOrder(id: 1));
      await repo.updateStatus('u1', id, OrderStatus.cancelled);
      final list = await repo.watch('u1').first;
      expect(list.single.status, OrderStatus.cancelled);
    });

    test('3.5 CloudOrdersProvider — bind, upload, cancel, гарах', () async {
      final db = FakeFirebaseFirestore();
      final provider = CloudOrdersProvider(OrderCloudRepository(db));
      addTearDown(provider.dispose);
      expect(await provider.upload(sampleOrder(id: 1)), isFalse, reason: 'нэвтрээгүй бол upload хийхгүй');

      provider.bind('u1');
      expect(provider.isLoading, isTrue);
      await flush();
      expect(provider.isLoading, isFalse);
      expect(await provider.upload(sampleOrder(id: 1)), isTrue);
      await flush();
      expect(provider.orders.length, 1);

      final remoteId = provider.orders.single.remoteId!;
      expect(await provider.cancel(remoteId), isTrue);
      await flush();
      expect(provider.orders.single.status, OrderStatus.cancelled);
      expect(await provider.cancel(remoteId), isFalse, reason: 'цуцлагдсаныг дахин цуцлахгүй');

      provider.bind(null);
      expect(provider.orders, isEmpty);
      expect(provider.uid, isNull);
    });
  });

  group('4. Дуртай бараа — үүлэн синхрончлол', () {
    test('4.1 FavoritesCloudRepository — add, fetch, remove', () async {
      final db = FakeFirebaseFirestore();
      final repo = FavoritesCloudRepository(db);
      await repo.add('u1', bag);
      await repo.addAll('u1', [shoe]);
      final doc = await db.collection('users').doc('u1').collection('favorites').doc('1').get();
      expect(doc.data()!['title'], 'Bag');
      expect((await repo.fetch('u1')).map((p) => p.id).toSet(), {1, 2});
      await repo.remove('u1', 1);
      expect((await repo.fetch('u1')).map((p) => p.id), [2]);
    });

    test('4.2 attachCloud — локал ба үүлэн жагсаалтыг нэгтгэнэ', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = FakeFirebaseFirestore();
      final repo = FavoritesCloudRepository(db);
      await repo.add('u1', shoe); // өөр төхөөрөмжөөс нэмсэн
      final favorites = FavoritesProvider(prefs)..toggle(bag); // энэ төхөөрөмжид
      await favorites.attachCloud(repo, 'u1');
      expect(favorites.items.map((p) => p.id).toSet(), {1, 2});
      expect((await repo.fetch('u1')).map((p) => p.id).toSet(), {1, 2});
      expect(prefs.getStringList(FavoritesProvider.storageKey)!.length, 2, reason: 'локалд ч хадгална');
    });

    test('4.3 toggle — нэвтэрсэн бол үүлэнд ч бичнэ', () async {
      final db = FakeFirebaseFirestore();
      final repo = FavoritesCloudRepository(db);
      final favorites = FavoritesProvider();
      await favorites.attachCloud(repo, 'u1');
      favorites.toggle(bag);
      await flush();
      expect((await repo.fetch('u1')).map((p) => p.id), [1]);
      favorites.toggle(bag);
      await flush();
      expect(await repo.fetch('u1'), isEmpty);
    });

    test('4.4 гарсны дараа үүлэнд бичихгүй, локал хэвээр', () async {
      final db = FakeFirebaseFirestore();
      final repo = FavoritesCloudRepository(db);
      final favorites = FavoritesProvider();
      await favorites.attachCloud(repo, 'u1');
      favorites.toggle(bag);
      await flush();
      await favorites.attachCloud(repo, null);
      favorites.toggle(shoe);
      await flush();
      expect(favorites.items.map((p) => p.id).toSet(), {1, 2});
      expect((await repo.fetch('u1')).map((p) => p.id), [1]);
    });
  });

  group('5. Push мэдэгдэл (FCM)', () {
    test('5.1 routeFromData — зөвшөөрөгдсөн зам, productId', () {
      expect(routeFromData({'route': '/orders'}), '/orders');
      expect(routeFromData({'route': '/product/12'}), '/product/12');
      expect(routeFromData({'productId': '7'}), '/product/7');
      expect(routeFromData({'productId': 7}), '/product/7');
      expect(routeFromData({'route': 'https://evil.example'}), isNull);
      expect(routeFromData({'route': '/product/abc'}), isNull);
      expect(routeFromData({'route': '/admin'}), isNull);
      expect(routeFromData({'productId': '-1'}), isNull);
      expect(routeFromData({}), isNull);
      expect(const PushMessage(data: {'route': '/cart'}).route, '/cart');
    });

    test('5.2 токеныг users/{uid}.fcmTokens-д хадгалж, гарахад хасна', () async {
      final db = FakeFirebaseFirestore();
      final push = FakePush();
      final provider = PushProvider(push, PushTokenRepository(db));
      addTearDown(provider.dispose);
      await provider.init();
      expect(provider.permissionGranted, isTrue);
      expect(provider.token, 'fcm-token-1');

      await provider.bindUser('u1');
      Future<List<dynamic>?> tokensOf(String uid) async =>
          (await db.collection('users').doc(uid).get()).data()?['fcmTokens'] as List?;
      expect(await tokensOf('u1'), ['fcm-token-1']);

      push.refresh.add('fcm-token-2');
      await flush();
      await flush();
      expect(provider.token, 'fcm-token-2');
      expect(await tokensOf('u1'), containsAll(['fcm-token-1', 'fcm-token-2']));

      await provider.bindUser('u2');
      expect(await tokensOf('u1'), isNot(contains('fcm-token-2')), reason: 'өмнөх хэрэглэгчээс хасна');
      expect(await tokensOf('u2'), ['fcm-token-2']);
    });

    test('5.3 foreground → onForeground, дарсан → onOpen(зам)', () async {
      final push = FakePush(initial: const PushMessage(data: {'route': '/orders'}));
      final shown = <PushMessage>[];
      final opened = <String>[];
      final provider = PushProvider(push, null, onForeground: shown.add, onOpen: opened.add);
      addTearDown(provider.dispose);
      await provider.init();
      expect(opened, ['/orders'], reason: 'хаалттай үед дарж нээсэн мэдэгдэл');

      push.messages.add(const PushMessage(title: 'Хямдрал', body: '-20%', data: {'productId': '5'}));
      await flush();
      expect(shown.single.title, 'Хямдрал');
      expect(provider.lastMessage?.body, '-20%');
      expect(opened.length, 1, reason: 'foreground мэдэгдэл автоматаар шилжүүлэхгүй');

      push.opened.add(const PushMessage(data: {'productId': '5'}));
      push.opened.add(const PushMessage(data: {'route': '/admin'}));
      await flush();
      expect(opened, ['/orders', '/product/5']);
    });
  });

  group('6. UI ба бүтэн апп', () {
    Future<void> pumpApp(
      WidgetTester tester, {
      MockFirebaseAuth? auth,
      FakeFirebaseFirestore? db,
      FakePush? push,
      bool firebase = true,
      bool shopLiteSignedIn = true,
    }) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final database = await openAppDatabase(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
      addTearDown(database.close);
      await tester.pumpWidget(
        ShopLiteApp(
          prefs: prefs,
          database: database,
          httpClient: mockClient,
          tokenStorage: MemoryTokenStorage(shopLiteSignedIn ? 'token-123' : null), // dummyjson-д нэвтэрсэн эсэх
          firebaseAuth: firebase ? (auth ?? MockFirebaseAuth()) : null,
          firestore: firebase ? (db ?? FakeFirebaseFirestore()) : null,
          messaging: firebase ? push : null,
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openAccount(WidgetTester tester) async {
      await tester.tap(find.text('Профайл').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-cloud')));
      await tester.pumpAndSettle();
    }

    testWidgets('6.1 Профайл → /account: формын шалгалт', (tester) async {
      await pumpApp(tester);
      await openAccount(tester);
      expect(find.byType(AccountScreen), findsOneWidget);
      await tester.enterText(find.byKey(const Key('account-email')), 'bat');
      await tester.tap(find.byKey(const Key('account-submit')));
      await tester.pumpAndSettle();
      expect(find.text('И-мэйл буруу байна'), findsOneWidget);
      expect(find.text('Нууц үгээ оруулна уу'), findsOneWidget);

      await tester.tap(find.text('Бүртгүүлэх').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('account-password')), 'secret1');
      await tester.enterText(find.byKey(const Key('account-confirm')), 'secret2');
      await tester.tap(find.byKey(const Key('account-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Нэрээ оруулна уу'), findsOneWidget);
      expect(find.text('Нууц үг таарахгүй байна'), findsOneWidget);
    });

    testWidgets('6.2 бүртгүүлэх → нэвтэрсэн төлөв, гарах', (tester) async {
      final auth = MockFirebaseAuth();
      await pumpApp(tester, auth: auth);
      await openAccount(tester);
      await tester.tap(find.text('Бүртгүүлэх').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('account-name')), 'Бат');
      await tester.enterText(find.byKey(const Key('account-email')), 'bat@mail.mn');
      await tester.enterText(find.byKey(const Key('account-password')), 'secret1');
      await tester.enterText(find.byKey(const Key('account-confirm')), 'secret1');
      await tester.tap(find.byKey(const Key('account-submit')));
      await tester.pumpAndSettle();
      expect(auth.currentUser?.email, 'bat@mail.mn');
      expect(find.text('Бат'), findsOneWidget);
      expect(find.byKey(const Key('account-signout')), findsOneWidget);

      await tester.tap(find.byKey(const Key('account-signout')));
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
      expect(find.byKey(const Key('account-submit')), findsOneWidget);
    });

    testWidgets('6.3 нэвтэрсэн үед захиалга Firestore-д очиж, «Үүлэн» табд харагдана', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'bat@mail.mn'),
      );
      final db = FakeFirebaseFirestore();
      final push = FakePush();
      await pumpApp(tester, auth: auth, db: db, push: push);

      final context = tester.element(find.byType(Navigator).first);
      context.read<CartProvider>().add(bag, quantity: 2);
      await tester.pump();
      await tester.tap(find.text('Сагс').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cart-checkout')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('checkout-phone')), '99112233');
      await tester.enterText(find.byKey(const Key('checkout-address')), 'БЗД, 26-р хороо, 15-р байр');
      await tester.tap(find.byKey(const Key('checkout-submit')));
      await tester.pumpAndSettle();

      final docs = (await ordersOf(db, 'u1').get()).docs;
      expect(docs.length, 1);
      expect(docs.single.data()['items'], hasLength(1));
      expect(find.byType(OrdersScreen), findsOneWidget);
      await tester.tap(find.text('Үүлэн'));
      await tester.pumpAndSettle();
      expect(find.text(OrderStatus.pending.label), findsOneWidget);
      expect(context.read<CloudOrdersProvider>().orders.length, 1);

      final user = await db.collection('users').doc('u1').get();
      expect(user.data()?['fcmTokens'], ['fcm-token-1'], reason: 'push токен хэрэглэгчид хадгалагдана');
    });

    testWidgets('6.4 Firebase-гүй үед апп өмнөх шигээ ажиллана', (tester) async {
      await pumpApp(tester, firebase: false);
      await tester.tap(find.text('Профайл').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-cloud')), findsOneWidget, reason: 'тохируулаагүй ч мөр харагдана');
      expect(find.text('Firebase тохируулаагүй'), findsOneWidget);
      expect(find.text('Миний захиалгууд'), findsOneWidget);
      final context = tester.element(find.byType(Navigator).first);
      expect(context.read<CloudAuthProvider>().isAvailable, isFalse);
      await tester.tap(find.text('Миний захиалгууд'));
      await tester.pumpAndSettle();
      expect(find.byType(TabBar), findsNothing, reason: 'үүлэн таб харагдахгүй');
    });
    testWidgets('6.5 /login «Үүлэн бүртгэл» таб: Firebase-ээр нэвтэрч хамгаалагдсан зам нээгдэнэ', (tester) async {
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'u1', email: 'bat@mail.mn', displayName: 'Бат'),
      );
      await pumpApp(tester, auth: auth, shopLiteSignedIn: false);
      final context = tester.element(find.byType(Navigator).first);
      expect(context.read<AuthProvider>().isLoggedIn, isFalse);

      GoRouter.of(context).go('/orders');
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget, reason: 'нэвтрээгүй тул /login руу');
      expect(find.byKey(const Key('login-username')), findsOneWidget, reason: 'ShopLite таб эхэнд');

      await tester.tap(find.byKey(const Key('login-tab-cloud')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('account-email')), 'bat@mail.mn');
      await tester.enterText(find.byKey(const Key('account-password')), 'secret1');
      await tester.tap(find.byKey(const Key('account-submit')));
      await tester.pumpAndSettle();
      expect(auth.currentUser?.email, 'bat@mail.mn');
      expect(find.byType(OrdersScreen), findsOneWidget, reason: 'from=/orders руу буцна');

      GoRouter.of(context).go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Бат'), findsOneWidget, reason: 'профайлын толгойд Firebase хэрэглэгч');
    });

    testWidgets('6.6 Нүүр, Дуртай бараа, Checkout үүлэн төлөвийг харуулна', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'bat@mail.mn'),
      );
      await pumpApp(tester, auth: auth);
      final status = find.byKey(const Key('cloud-status'));
      expect(status, findsOneWidget, reason: 'нүүр дэлгэц');
      expect(find.textContaining('bat@mail.mn'), findsOneWidget);

      final context = tester.element(find.byType(Navigator).first);
      GoRouter.of(context).push('/favorites');
      await tester.pumpAndSettle();
      final icon = tester.widget<Icon>(find.byKey(const Key('favorites-sync')));
      expect(icon.icon, Icons.cloud_done_outlined);
      expect(status, findsOneWidget);

      await auth.signOut();
      await tester.pumpAndSettle();
      expect(tester.widget<Icon>(find.byKey(const Key('favorites-sync'))).icon, Icons.cloud_off_outlined);
      expect(find.textContaining('Зөвхөн энэ төхөөрөмжид'), findsOneWidget);

      context.read<CartProvider>().add(bag);
      GoRouter.of(context).go('/checkout');
      await tester.pumpAndSettle();
      expect(find.textContaining('Захиалга зөвхөн энэ төхөөрөмжид'), findsOneWidget);
    });
  });
}
