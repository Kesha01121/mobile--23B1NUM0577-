import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/favorites_provider.dart';
import '../widgets/product_image.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>().items;

    return Scaffold(
      appBar: AppBar(title: const Text('Дуртай бараа')),
      body: favorites.isEmpty
          ? const Center(child: Text('Дуртай бараа алга'))
          : ListView.builder(
              itemCount: favorites.length,
              itemBuilder: (context, index) {
                final product = favorites[index];
                return ListTile(
                  leading: SizedBox(
                    width: 56,
                    height: 56,
                    child: ProductImage(url: product.thumbnail),
                  ),
                  title: Text(product.title),
                  subtitle: Text(
                    '\$${product.discountedPrice.toStringAsFixed(2)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.favorite),
                    onPressed: () =>
                        context.read<FavoritesProvider>().toggle(product),
                  ),
                  onTap: () => context.push('/product/${product.id}'),
                );
              },
            ),
    );
  }
}