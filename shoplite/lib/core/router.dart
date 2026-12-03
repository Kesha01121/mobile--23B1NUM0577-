import 'package:go_router/go_router.dart';

import '../screens/cart_screen.dart';
import '../screens/catalog_screen.dart';
// ignore: unused_import
import '../screens/favorites_screen.dart';
import '../screens/home_screen.dart';
import '../screens/home_shell.dart';
// ignore: unused_import
import '../screens/product_detail_screen.dart';
import '../screens/profile_screen.dart';

/// Аппын бүх зам.
///
///   /               Нүүр      ┐
///   /catalog        Каталог   │ StatefulShellRoute — NavigationBar-тай,
///   /cart           Сагс      │ таб бүр өөрийн Navigator, төлөвтэй
///   /profile        Профайл   ┘
///   /product/:id    Дэлгэрэнгүй (NavigationBar-гүй, бүтэн дэлгэц)   ← TODO C1
///   /favorites      Дуртай бараа                                    ← TODO C2
GoRouter createRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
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
      // TODO C1: GoRoute(path: '/product/:id', ...) — ShellRoute-ийн ГАДНА.
      //   state.pathParameters['id']-г int болго (int.tryParse; буруу бол -1)
      //   → ProductDetailScreen(productId: ...)
      GoRoute(
        path: '/product/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? ' ') ?? -1;
          return ProductDetailScreen(productId: id);
        },
        ),
              // TODO C2: GoRoute(path: '/favorites', ...) → const FavoritesScreen()

        GoRoute(
          path: '/favorites',
          builder: (context, state) => const FavoritesScreen(),
          ),
    ],
  );
} 
