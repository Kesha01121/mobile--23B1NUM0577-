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
import 'data/local/order_dao.dart';
import 'data/local/token_storage.dart';
import 'data/product_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/orders_provider.dart';
import 'providers/settings_provider.dart';

class ShopLiteApp extends StatefulWidget {
  /// Асинхрон эхлүүлэх шаардлагатай хамаарлуудыг main()-д бэлдэж дамжуулна.
  /// Тестэд [httpClient]-д MockClient, [tokenStorage]-д MemoryTokenStorage өгнө.
  const ShopLiteApp({
    super.key,
    required this.prefs,
    required this.database,
    this.tokenStorage,
    this.httpClient,
  });

  final SharedPreferences prefs;
  final Database database;
  final TokenStorage? tokenStorage;
  final http.Client? httpClient;

  @override
  State<ShopLiteApp> createState() => _ShopLiteAppState();
}

class _ShopLiteAppState extends State<ShopLiteApp> {
  late final ApiClient _api = ApiClient(client: widget.httpClient);
  late final AuthProvider _auth = AuthProvider(
    AuthRepository(_api),
    storage: widget.tokenStorage ?? SecureTokenStorage(),
  )..restore();
  late final GoRouter _router = createRouter(auth: _auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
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
        ChangeNotifierProvider(create: (_) => FavoritesProvider(widget.prefs)),
        ChangeNotifierProvider(create: (_) => SettingsProvider(widget.prefs)),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp.router(
          title: 'ShopLite',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
