import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/product_repository.dart';
import '../models/product_page.dart';
import '../widgets/cloud_status_banner.dart';
import '../widgets/error_view.dart';
import '../widgets/product_card.dart';

/// Нүүр: баннер, үүлэн бүртгэлийн төлөв (Лаб 6) ба API-гаас ачаалсан онцлох бараа (FutureBuilder).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Future-ийг build() дотор биш, initState-д нэг удаа үүсгэнэ —
  // эс бөгөөс rebuild бүрт шинэ хүсэлт илгээгдэнэ.
  late Future<ProductPage> _featured;

  @override
  void initState() {
    super.initState();
    _featured = _load();
  }

  Future<ProductPage> _load() => context.read<ProductRepository>().fetchProducts(limit: 6, skip: 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('ShopLite')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(colors: [theme.colorScheme.primary, theme.colorScheme.tertiary]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Улирлын хямдрал',
                  style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.onPrimary),
                ),
                const SizedBox(height: 4),
                Text('Сонгосон бараа 15% хүртэл хямдарлаа', style: TextStyle(color: theme.colorScheme.onPrimary)),
              ],
            ),
          ),
          // Лаб 6: үүлэн бүртгэлийн төлөв
          CloudStatusBanner(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            signedIn: (email) => 'Сайн уу, $email — захиалга, дуртай бараа үүлэнд хадгалагдаж байна',
            signedOut: 'Үүлэн бүртгэл үүсгээд захиалга, дуртай бараагаа бүх төхөөрөмжөөс хараарай',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text('Онцлох бараа', style: theme.textTheme.titleMedium),
          ),
          SizedBox(
            height: 250,
            child: FutureBuilder<ProductPage>(
              future: _featured,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ErrorView(message: 'Ачаалж чадсангүй', onRetry: () => setState(() => _featured = _load()));
                }
                final products = snapshot.requireData.products;
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => SizedBox(
                    width: 160,
                    child: ProductCard(product: products[i], onTap: () => context.push('/product/${products[i].id}')),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
