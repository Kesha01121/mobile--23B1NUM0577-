import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../models/order_status.dart';
import '../models/product.dart';
import '../providers/cloud_orders_provider.dart';
import '../providers/orders_provider.dart';

/// /orders — захиалгын түүх.
///
/// Лаб 6: Firebase-д нэвтэрсэн бол 2 таб — «Энэ төхөөрөмж» (SQLite) ба
/// «Үүлэн» (Firestore, бүх төхөөрөмжийн захиалга, бодит цагт шинэчлэгдэнэ).
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<CloudOrdersProvider?>();
    if (cloud == null || cloud.uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Миний захиалгууд')),
        body: const _LocalOrdersList(),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Миний захиалгууд'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.phone_android), text: 'Энэ төхөөрөмж'),
            Tab(icon: Icon(Icons.cloud_outlined), text: 'Үүлэн'),
          ]),
        ),
        body: const TabBarView(children: [_LocalOrdersList(), _CloudOrdersList()]),
      ),
    );
  }
}

class _LocalOrdersList extends StatelessWidget {
  const _LocalOrdersList();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrdersProvider>();
    return _OrderList(
      orders: provider.orders,
      isLoading: provider.isLoading,
      titleOf: (o) => 'Захиалга #${o.id}',
      onCancel: (o) => context.read<OrdersProvider>().cancel(o.id!),
    );
  }
}

class _CloudOrdersList extends StatelessWidget {
  const _CloudOrdersList();

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<CloudOrdersProvider>();
    if (cloud.error != null && cloud.orders.isEmpty) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(cloud.error!)));
    }
    return _OrderList(
      orders: cloud.orders,
      isLoading: cloud.isLoading,
      titleOf: (o) => 'Захиалга ${o.remoteId!.substring(o.remoteId!.length - 6)}',
      onCancel: (o) => context.read<CloudOrdersProvider>().cancel(o.remoteId!),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({required this.orders, required this.isLoading, required this.titleOf, required this.onCancel});

  final List<Order> orders;
  final bool isLoading;
  final String Function(Order) titleOf;
  final void Function(Order) onCancel;

  @override
  Widget build(BuildContext context) {
    return switch ((isLoading, orders.isEmpty)) {
      (true, true) => const Center(child: CircularProgressIndicator()),
      (false, true) => const Center(child: Text('Захиалга алга')),
      _ => ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, i) => _OrderCard(
            order: orders[i],
            title: titleOf(orders[i]),
            onCancel: () => onCancel(orders[i]),
          ),
        ),
    };
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.title, required this.onCancel});

  final Order order;
  final String title;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = order.createdAt.toLocal().toString().substring(0, 16);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(title),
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
                onPressed: onCancel,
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
