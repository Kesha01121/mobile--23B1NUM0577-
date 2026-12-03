import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/favorites_provider.dart';
import '../providers/settings_provider.dart';

/// Профайл ба тохиргоо. Харанхуй горим SettingsProvider-т хадгалагдана.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final favoriteCount = context.select<FavoritesProvider, int>((f) => f.count);

    return Scaffold(
      appBar: AppBar(title: const Text('Профайл')),
      body: ListView(
        children: [
          const ListTile(
            leading: CircleAvatar(child: Icon(Icons.person)),
            title: Text('Зочин'),
            subtitle: Text('Нэвтрээгүй байна'),
          ),
          const Divider(),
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
        ],
      ),
    );
  }
}
