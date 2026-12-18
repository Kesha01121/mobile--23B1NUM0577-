// Лаборатори 5 — Даалгавар D2. Захиалгын түүх (SQLite-аас).
// _OrderCard, _StatusChip бэлэн; OrdersScreen.build-ийг бөглөнө.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../models/order_status.dart';
import '../models/product.dart';
import '../providers/orders_provider.dart';

/// /orders — захиалгын түүх.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrdersProvider>();
    final orders = provider.orders;

    return Scaffold(
      appBar: AppBar(title: const Text('Миний захиалгууд')),
      // TODO 5.6 Record + pattern switch ашигла:
      //   switch ((provider.isLoading, orders.isEmpty)) {
      //     (true, true)  => CircularProgressIndicator (Center),
      //     (false, true) => Text('Захиалга алга') (Center),
      //     _             => ListView.builder(... _OrderCard(order: orders[i])),
      //   }
      body: switch ((provider.isLoading, orders.isEmpty)) {
        (true, true) => const Center(child: CircularProgressIndicator()),
        (false, true) => const Center(child: Text('Захиалга алга')),
        _ => ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, i) => _OrderCard(order: orders[i]),
          ),
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = order.createdAt.toLocal().toString().substring(0, 16);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text('Захиалга #${order.id}'),
        subtitle: Text('$date · ${order.itemCount} бараа · ${order.total.asPrice}'),
        trailing: _StatusChip(status: order.status),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in order.items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(item.title),
              trailing: Text('${item.quantity} × ${item.price.asPrice}'),
            ),
          Text('${order.delivery.label} · ${order.address}', style: theme.textTheme.bodySmall),
          if (order.status.canCancel)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.read<OrdersProvider>().cancel(order.id!),
                child: const Text('Цуцлах'),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      OrderStatus.pending || OrderStatus.paid => scheme.primaryContainer,
      OrderStatus.shipped => scheme.tertiaryContainer,
      OrderStatus.delivered => scheme.secondaryContainer,
      OrderStatus.cancelled => scheme.errorContainer,
    };
    return Chip(
      label: Text(status.label),
      backgroundColor: color,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
