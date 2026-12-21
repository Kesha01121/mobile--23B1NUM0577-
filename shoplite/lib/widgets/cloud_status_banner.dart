import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/cloud_auth_provider.dart';

/// Үүлэн синхрончлолын төлөвийг харуулах жижиг карт (Лаб 6).
///
/// Нүүр, Дуртай бараа, Checkout дэлгэцүүд ашиглана. Дарахад /account нээгдэнэ.
/// CloudAuthProvider байхгүй (Лаб 4-ийн тест) бол юу ч зурахгүй.
class CloudStatusBanner extends StatelessWidget {
  const CloudStatusBanner({
    super.key,
    required this.signedIn,
    required this.signedOut,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  /// Нэвтэрсэн үеийн текст — и-мэйлийг аргументаар авна.
  final String Function(String email) signedIn;

  /// Нэвтрээгүй үеийн текст.
  final String signedOut;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<CloudAuthProvider?>();
    if (cloud == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    final (IconData icon, String text, Color color) = switch (cloud) {
      CloudAuthProvider(isAvailable: false) => (
        Icons.cloud_off_outlined,
        'Firebase тохируулаагүй — өгөгдөл зөвхөн энэ төхөөрөмжид',
        scheme.surfaceContainerHighest,
      ),
      CloudAuthProvider(isSignedIn: true) => (
        Icons.cloud_done_outlined,
        signedIn(cloud.user!.email),
        scheme.primaryContainer,
      ),
      _ => (Icons.cloud_queue, signedOut, scheme.secondaryContainer),
    };

    return Card(
      key: const Key('cloud-status'),
      margin: margin,
      color: color,
      elevation: 0,
      child: ListTile(
        leading: Icon(icon),
        title: Text(text),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/account'),
      ),
    );
  }
}
