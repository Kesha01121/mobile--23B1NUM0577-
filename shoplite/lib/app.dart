// show — firebase_auth-д ч `AuthProvider` гэсэн класс бий (нэрийн давхцал).
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/api_client.dart';
import 'data/auth_repository.dart';
import 'data/firebase/cloud_auth_repository.dart';
import 'data/firebase/favorites_cloud_repository.dart';
import 'data/firebase/order_cloud_repository.dart';
import 'data/firebase/push_messaging.dart';
import 'data/local/order_dao.dart';
import 'data/local/token_storage.dart';
import 'data/product_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/cloud_auth_provider.dart';
import 'providers/cloud_orders_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/orders_provider.dart';
import 'providers/push_provider.dart';
import 'providers/settings_provider.dart';

class ShopLiteApp extends StatefulWidget {
  /// Асинхрон эхлүүлэх шаардлагатай хамаарлуудыг main()-д бэлдэж дамжуулна.
  /// Тестэд [httpClient]-д MockClient, [tokenStorage]-д MemoryTokenStorage өгнө.
  ///
  /// Лаб 6: [firebaseAuth], [firestore] өгвөл үүлэн боломжууд идэвхжинэ.
  /// Тестэд MockFirebaseAuth, FakeFirebaseFirestore өгнө; өгөхгүй бол
  /// апп Лаб 5 шиг офлайн ажиллана.
  const ShopLiteApp({
    super.key,
    required this.prefs,
    required this.database,
    this.tokenStorage,
    this.httpClient,
    this.firebaseAuth,
    this.firestore,
    this.messaging,
  });

  final SharedPreferences prefs;
  final Database database;
  final TokenStorage? tokenStorage;
  final http.Client? httpClient;
  final FirebaseAuth? firebaseAuth;
  final FirebaseFirestore? firestore;
  final PushMessaging? messaging;

  @override
  State<ShopLiteApp> createState() => _ShopLiteAppState();
}

class _ShopLiteAppState extends State<ShopLiteApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  late final ApiClient _api = ApiClient(client: widget.httpClient);
  late final AuthProvider _auth = AuthProvider(
    AuthRepository(_api),
    storage: widget.tokenStorage ?? SecureTokenStorage(),
  )..restore();
  // TODO F2. router.dart-д cloud параметр нэмсний дараа: createRouter(auth: _auth, cloud: _cloudAuth)
  late final GoRouter _router = createRouter(auth: _auth, cloud: _cloudAuth);

  // ---- Лаб 6: Firebase
  late final FirebaseFirestore? _db = widget.firestore;
  late final CloudAuthProvider _cloudAuth = CloudAuthProvider(
    widget.firebaseAuth == null ? null : CloudAuthRepository(widget.firebaseAuth!),
  );
  late final CloudOrdersProvider _cloudOrders = CloudOrdersProvider(
    _db == null ? null : OrderCloudRepository(_db),
  );
  late final FavoritesProvider _favorites = FavoritesProvider(widget.prefs);
  late final PushProvider _push = PushProvider(
    widget.messaging,
    _db == null ? null : PushTokenRepository(_db),
    onForeground: _showPush,
    onOpen: _router.go,
  );

  @override
  void initState() {
    super.initState();
    _cloudAuth.addListener(_onCloudUserChanged);
    _onCloudUserChanged();
    _push.init();
  }

  /// Firebase хэрэглэгч солигдоход (нэвтрэх / гарах / auto-login)
  /// үүлэн захиалга, дуртай бараа, push токеныг шинэ uid-тай холбоно.
  void _onCloudUserChanged() {
    final uid = _cloudAuth.uid;
    if (uid == _cloudOrders.uid && uid == _favorites.cloudUid) return;
    _cloudOrders.bind(uid);
    _favorites.attachCloud(_db == null ? null : FavoritesCloudRepository(_db), uid);
    _push.bindUser(uid);
  }

  void _showPush(PushMessage m) {
    final route = m.route;
    _messengerKey.currentState?.showSnackBar(SnackBar(
      content: Text([m.title, m.body].whereType<String>().join('\n')),
      action: route == null ? null : SnackBarAction(label: 'Харах', onPressed: () => _router.go(route)),
    ));
  }

  @override
  void dispose() {
    _cloudAuth.removeListener(_onCloudUserChanged);
    _router.dispose();
    _auth.dispose();
    _cloudAuth.dispose();
    _cloudOrders.dispose();
    _favorites.dispose();
    _push.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Repository / DAO — өөрчлөгддөггүй тул энгийн Provider
        Provider(create: (_) => ProductRepository(_api)),
        Provider(create: (_) => OrderDao(widget.database)),
        // Төлөв — ChangeNotifierProvider
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider(create: (c) => CatalogProvider(c.read<ProductRepository>())..loadInitial()),
        ChangeNotifierProvider(create: (c) => OrdersProvider(c.read<OrderDao>())..load()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider.value(value: _favorites),
        ChangeNotifierProvider(create: (_) => SettingsProvider(widget.prefs)),
        // Лаб 6 — State-д үүсгэсэн тул .value (dispose-ийг өөрсдөө хийнэ)
        ChangeNotifierProvider.value(value: _cloudAuth),
        ChangeNotifierProvider.value(value: _cloudOrders),
        ChangeNotifierProvider.value(value: _push),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp.router(
          title: 'ShopLite',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
