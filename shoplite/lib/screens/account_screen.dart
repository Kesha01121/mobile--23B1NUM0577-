// Лаборатори 6. Firebase бүртгэлийн дэлгэц (бэлэн) — форм нь widgets/cloud_auth_form.dart (TODO F1).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/cloud_auth_provider.dart';
import '../providers/cloud_orders_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/push_provider.dart';
import '../widgets/cloud_auth_form.dart';

/// /account — Firebase бүртгэл (Лаб 6).
///
/// Нэвтрээгүй бол нэвтрэх / бүртгүүлэх форм, нэвтэрсэн бол синхрончлолын
/// төлөв, «Захиалгыг үүл рүү хуулах», «Гарах».
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<CloudAuthProvider?>();

    return Scaffold(
      appBar: AppBar(title: const Text('Үүлэн бүртгэл')),
      body: switch (cloud) {
        null || CloudAuthProvider(isAvailable: false) => const _NotConfigured(),
        CloudAuthProvider(isSignedIn: true) => const _SignedInView(),
        _ => const CloudAuthForm(),
      },
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        'Firebase тохируулаагүй байна.\n`flutterfire configure` ажиллуулаад аппыг дахин эхлүүлнэ үү.',
        textAlign: TextAlign.center,
      ),
    ),
  );
}

class _SignedInView extends StatelessWidget {
  const _SignedInView();

  Future<void> _backup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final local = context.read<OrdersProvider>().orders;
    final count = await context.read<CloudOrdersProvider>().uploadAll(local);
    messenger.showSnackBar(SnackBar(content: Text('$count захиалгыг үүл рүү хууллаа')));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<CloudAuthProvider>();
    final user = auth.user!;
    final cloudCount = context.select<CloudOrdersProvider, int>((c) => c.orders.length);
    final push = context.watch<PushProvider?>();

    return ListView(
      children: [
        ListTile(
          leading: CircleAvatar(child: Text(user.label.characters.first.toUpperCase())),
          title: Text(user.label),
          subtitle: Text(user.email),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.cloud_done_outlined),
          title: const Text('Үүлэн дэх захиалга'),
          trailing: Text('$cloudCount'),
        ),
        ListTile(
          leading: const Icon(Icons.cloud_upload_outlined),
          title: const Text('Энэ төхөөрөмжийн захиалгыг үүл рүү хуулах'),
          subtitle: const Text('Давхардахгүй — дахин дарахад дарж бичнэ'),
          onTap: () => _backup(context),
        ),
        if (push != null && push.isAvailable)
          ListTile(
            leading: Icon(
              push.permissionGranted ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
            ),
            title: Text(push.permissionGranted ? 'Мэдэгдэл идэвхтэй' : 'Мэдэгдэл зөвшөөрөөгүй'),
            subtitle: push.token == null
                ? null
                : SelectableText('FCM токен: ${push.token}', maxLines: 2, style: Theme.of(context).textTheme.bodySmall),
          ),
        ListTile(
          key: const Key('account-signout'),
          leading: const Icon(Icons.logout),
          title: const Text('Үүлэн бүртгэлээс гарах'),
          onTap: auth.signOut,
        ),
      ],
    );
  }
}
