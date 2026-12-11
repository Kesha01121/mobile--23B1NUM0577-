import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// ignore: unused_import
import '../data/api_client.dart';
import '../data/product_repository.dart';
import '../models/cart.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../widgets/error_view.dart';
import '../widgets/price_tag.dart';
import '../widgets/product_image.dart';
import '../widgets/rating_stars.dart';

/// /product/:id — барааны дэлгэрэнгүйг API-гаас ачаална.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<Product> _product;

  @override
  void initState() {
    super.initState();
    _product = _load();
  }

  Future<Product> _load() => context.read<ProductRepository>().fetchProduct(widget.productId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Product>(
      future: _product,
      builder: (context, snapshot) {
        if (snapshot.hasData) return _ProductDetailView(product: snapshot.requireData);
        final error = snapshot.error;
        return Scaffold(
          appBar: AppBar(),
          body: switch (error) {
            null => const Center(child: CircularProgressIndicator()),
            // TODO D7: object pattern-оор хоёр case нэм (дараалал чухал):
            //   ApiException(statusCode: 404) → Center(child: Text('Бараа олдсонгүй'))
            //   ApiException(:final message)  → ErrorView(message: message,
            //       onRetry: () => setState(() => _product = _load()))
            ApiException(statusCode: 404) => const Center(child: Text('Бараа олдсонгүй')),
            ApiException(:final message) => ErrorView(
                message: message,
                onRetry: () => setState(() => _product = _load()),
              ),
            _ => ErrorView(message: '$error'),
          },
        );
      },
    );
  }
}

class _ProductDetailView extends StatelessWidget {
  const _ProductDetailView({required this.product});

  final Product product;

  void _addToCart(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    try {
      context.read<CartProvider>().add(product);
      messenger.showSnackBar(const SnackBar(content: Text('Сагсанд нэмэгдлээ')));
    } on OutOfStockException {
      messenger.showSnackBar(const SnackBar(content: Text('Нөөц хүрэлцэхгүй байна')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFavorite = context.select<FavoritesProvider, bool>((f) => f.isFavorite(product.id));
    final inCart = context.select<CartProvider, int>((c) => c.quantityOf(product.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Дуртайгаас хасах' : 'Дуртайд нэмэх',
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
            color: isFavorite ? theme.colorScheme.error : null,
            onPressed: () => context.read<FavoritesProvider>().toggle(product),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 1.3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Hero(
                tag: 'product-${product.id}',
                child: ProductImage(url: product.thumbnail, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(product.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          RatingStars(rating: product.rating, size: 20),
          const SizedBox(height: 8),
          PriceTag(product: product),
          const SizedBox(height: 8),
          Text(
            product.inStock ? 'Нөөцөд: ${product.stock} ширхэг' : 'Нөөц дууссан',
            style: TextStyle(color: product.inStock ? null : theme.colorScheme.error),
          ),
          const SizedBox(height: 16),
          Text(product.description, style: theme.textTheme.bodyLarge),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: product.inStock ? () => _addToCart(context) : null,
            icon: const Icon(Icons.add_shopping_cart),
            label: Text(inCart > 0 ? 'Сагсанд нэмэх ($inCart)' : 'Сагсанд нэмэх'),
          ),
        ),
      ),
    );
  }
}
