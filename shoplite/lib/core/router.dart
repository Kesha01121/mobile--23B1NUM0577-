// Лаборатори 5 — Даалгавар D4. /checkout, /orders замууд ба redirect.
// (Лаб 4-ийн router.dart-ыг энэ файлаар солино — Лаб 3–4-ийн замууд хэвээр.)

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cloud_auth_provider.dart';
import '../screens/account_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/catalog_screen.dart';
import '../screens/checkout_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/home_screen.dart';
import '../screens/home_shell.dart';
import '../screens/login_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/product_detail_screen.dart';
import '../screens/profile_screen.dart';

/// Нэвтрээгүй хэрэглэгч орж болохгүй замууд.
const protectedPaths = {'/checkout', '/orders'};

/// Аппын бүх зам.
///
///   /               Нүүр      ┐
///   /catalog        Каталог   │ StatefulShellRoute — NavigationBar-тай
///   /cart           Сагс      │
///   /profile        Профайл   ┘
///   /product/:id    Дэлгэрэнгүй
///   /favorites      Дуртай бараа
///   /login          Нэвтрэх (?from=/буцах/зам)
///   /checkout       Захиалах          ┐ нэвтрээгүй бол
///   /orders         Захиалгын түүх    ┘ /login?from=... руу
///
/// [auth] өгөгдвөл нэвтрэх / гарах бүрт redirect-ийг дахин шалгана.
GoRouter createRouter({String initialLocation = '/', AuthProvider? auth, CloudAuthProvider? cloud}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: Listenable.merge([auth, cloud]),
    redirect: (context, state) {
      // TODO 5.3 Нэвтрээгүй (auth ?? context.read<AuthProvider>()).isLoggedIn == false
      //   бөгөөд state.uri.path нь protectedPaths-д байвал
      //   Uri(path: '/login', queryParameters: {'from': path}).toString() буцаа.
      //   (context.read-д package:provider/provider.dart import хэрэгтэй.)
      final path = state.uri.path;
      final shopLite = (auth ?? context.read<AuthProvider>()).isLoggedIn;
      final firebase = (cloud ?? context.read<CloudAuthProvider?>())?.isSignedIn ?? false;
      final loggedIn = shopLite || firebase;
      if (!loggedIn && protectedPaths.contains(path)) {
        return Uri(path: '/login', queryParameters: {'from': path}).toString();
      }
      return null; // өөрчлөхгүй
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/catalog', builder: (context, state) => const CatalogScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/product/:id',
        builder: (context, state) => ProductDetailScreen(
          productId: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrdersScreen(),
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountScreen(),
      ),
    ],
  );
}
