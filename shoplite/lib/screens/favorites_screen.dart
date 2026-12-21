import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/cloud_auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../widgets/cloud_status_banner.dart';
import '../widgets/product_image.dart';

/// /favorites — дуртай барааны жагсаалт.
///
/// Лаб 6: AppBar-ын үүлэн дүрс ба дээд талын карт синхрончлолын төлөвийг харуулна.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = context.watch<FavoritesProvider>();
    final favorites = favoritesProvider.items;
    final synced = favoritesProvider.cloudUid != null;
    final cloud = context.watch<CloudAuthProvider?>();
    const banner = CloudStatusBanner(
      signedIn: _syncedText,
      signedOut: 'Зөвхөн энэ төхөөрөмжид. Үүлэн бүртгэлээр нэвтэрвэл бусад төхөөрөмжөөс харагдана',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Дуртай бараа'),
        actions: [
          if (cloud != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Tooltip(
                message: synced ? 'Үүлэнтэй синхрончлогдсон' : 'Зөвхөн энэ төхөөрөмжид',
                child: Icon(
                  synced ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                  key: const Key('favorites-sync'),
                ),
              ),
            ),
        ],
      ),
      body: favorites.isEmpty
          ? ListView(
              children: const [
                banner,
                SizedBox(height: 120),
                Center(child: Text('Дуртай бараа алга')),
              ],
            )
          : ListView.separated(
              itemCount: favorites.length + 1,
              separatorBuilder: (_, i) => i == 0 ? const SizedBox.shrink() : const Divider(height: 1),
              itemBuilder: (context, i) {
                if (i == 0) return banner;
                final p = favorites[i - 1];
                return ListTile(
                  leading: SizedBox.square(dimension: 48, child: ProductImage(url: p.thumbnail)),
                  title: Text(p.title),
                  subtitle: Text(p.discountedPrice.asPrice),
                  trailing: IconButton(
                    tooltip: 'Хасах',
                    icon: const Icon(Icons.favorite),
                    onPressed: () => context.read<FavoritesProvider>().toggle(p),
                  ),
                  onTap: () => context.push('/product/${p.id}'),
                );
              },
            ),
    );
  }
}

String _syncedText(String email) => 'Үүлэнд хадгалагдаж байна ($email)';
