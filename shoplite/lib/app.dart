import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/api_client.dart';
import 'data/auth_repository.dart';
import 'data/product_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/settings_provider.dart';

class ShopLiteApp extends StatefulWidget {
  /// [httpClient] — тестэд MockClient өгч болно.
  const ShopLiteApp({super.key, this.httpClient});

  final http.Client? httpClient;

  @override
  State<ShopLiteApp> createState() => _ShopLiteAppState();
}

class _ShopLiteAppState extends State<ShopLiteApp> {
  late final ApiClient _api = ApiClient(client: widget.httpClient);
  late final GoRouter _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Repository — өөрчлөгддөггүй тул энгийн Provider
        Provider(create: (_) => ProductRepository(_api)),
        Provider(create: (_) => AuthRepository(_api)),
        // Төлөв — ChangeNotifierProvider
        ChangeNotifierProvider(create: (c) => CatalogProvider(c.read<ProductRepository>())..loadInitial()),
        ChangeNotifierProvider(create: (c) => AuthProvider(c.read<AuthRepository>())),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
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
