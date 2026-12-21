import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cloud_auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/settings_provider.dart';

/// Профайл ба тохиргоо.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final favoriteCount = context.select<FavoritesProvider, int>((f) => f.count);
    final cloud = context.watch<CloudAuthProvider?>();
    final cloudUser = cloud?.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Профайл')),
      body: ListView(
        children: [
          if (user == null && cloudUser != null)
            ListTile(
              leading: CircleAvatar(child: Text(cloudUser.label.characters.first)),
              title: Text(cloudUser.label),
              subtitle: Text(cloudUser.email),
            )
          else if (user == null)
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: const Text('Зочин'),
              subtitle: const Text('Нэвтрээгүй байна'),
              trailing: FilledButton(
                onPressed: () => context.push('/login'),
                child: const Text('Нэвтрэх'),
              ),
            )
          else
            ListTile(
              leading: CircleAvatar(child: Text(user.fullName.characters.first)),
              title: Text(user.fullName),
              subtitle: Text(user.email),
            ),
          const Divider(),
          if (cloud != null)
            ListTile(
              key: const Key('profile-cloud'),
              leading: Icon(cloud.isSignedIn ? Icons.cloud_done_outlined : Icons.cloud_off_outlined),
              title: const Text('Үүлэн бүртгэл'),
              subtitle: Text(switch (cloud) {
                CloudAuthProvider(isAvailable: false) => 'Firebase тохируулаагүй',
                CloudAuthProvider(isSignedIn: true) => cloud.user!.email,
                _ => 'Нэвтрээгүй — захиалга зөвхөн энэ төхөөрөмжид',
              }),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/account'),
            ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Миний захиалгууд'),
            onTap: () => context.push('/orders'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Дуртай бараа'),
            trailing: Text('$favoriteCount'),
            onTap: () => context.push('/favorites'),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Харанхуй горим'),
            value: settings.isDark,
            onChanged: settings.setDarkMode,
          ),
          if (user != null)
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Гарах'),
              onTap: auth.logout,
            ),
        ],
      ),
    );
  }
}
