import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/validators.dart';
import '../providers/auth_provider.dart';
import '../providers/cloud_auth_provider.dart';
import '../widgets/cloud_auth_form.dart';

/// /login — нэвтрэх. Амжилттай бол [from] зам руу (байхгүй бол /profile).
///
/// Лаб 6: хоёр таб — «ShopLite» (dummyjson, Лаб 4) ба «Үүлэн бүртгэл»
/// (Firebase). Аль нэгээр нэвтэрсэн ч /checkout, /orders нээгдэнэ.
/// CloudAuthProvider байхгүй (Лаб 4-ийн тест) бол зөвхөн ShopLite форм.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<CloudAuthProvider?>();
    if (cloud == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Нэвтрэх')),
        body: _ShopLiteLoginForm(from: from),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Нэвтрэх'),
          bottom: const TabBar(
            tabs: [
              Tab(key: Key('login-tab-shoplite'), icon: Icon(Icons.storefront_outlined), text: 'ShopLite'),
              Tab(key: Key('login-tab-cloud'), icon: Icon(Icons.cloud_outlined), text: 'Үүлэн бүртгэл'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ShopLiteLoginForm(from: from),
            _CloudLogin(cloud: cloud, from: from),
          ],
        ),
      ),
    );
  }
}

/// «Үүлэн бүртгэл» таб: Firebase тохируулаагүй / нэвтэрсэн / форм.
class _CloudLogin extends StatelessWidget {
  const _CloudLogin({required this.cloud, this.from});

  final CloudAuthProvider cloud;
  final String? from;

  @override
  Widget build(BuildContext context) {
    if (!cloud.isAvailable) {
      return const Center(
        key: Key('login-cloud-unavailable'),
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Firebase тохируулаагүй байна.\n`flutterfire configure` ажиллуулаад аппыг дахин эхлүүлнэ үү.\n\n'
            'Одоохондоо «ShopLite» табаар нэвтэрнэ үү.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (cloud.isSignedIn) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ListTile(
            leading: const Icon(Icons.cloud_done_outlined),
            title: Text(cloud.user!.label),
            subtitle: Text(cloud.user!.email),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => context.go(from ?? '/profile'), child: const Text('Үргэлжлүүлэх')),
        ],
      );
    }
    return CloudAuthForm(onSuccess: () => context.go(from ?? '/profile'));
  }
}

/// «ShopLite» таб — Лаб 4-ийн dummyjson нэвтрэлт.
class _ShopLiteLoginForm extends StatefulWidget {
  const _ShopLiteLoginForm({this.from});

  final String? from;

  @override
  State<_ShopLiteLoginForm> createState() => _ShopLiteLoginFormState();
}

class _ShopLiteLoginFormState extends State<_ShopLiteLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthProvider>().login(_username.text, _password.text);
    // await-ийн дараа виджет устсан байж болно
    if (ok && mounted) context.go(widget.from ?? '/profile');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextFormField(
            key: const Key('login-username'),
            controller: _username,
            decoration: const InputDecoration(
              labelText: 'Нэвтрэх нэр',
              helperText: 'Туршилтын хэрэглэгч: emilys',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
            validator: validateUsername,
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('login-password'),
            controller: _password,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Нууц үг',
              helperText: 'emilyspass',
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Харуулах' : 'Нуух',
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: validatePassword,
          ),
          if (auth.error != null) ...[
            const SizedBox(height: 16),
            Text(
              auth.error!,
              key: const Key('login-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('login-submit'),
            onPressed: auth.isLoading ? null : _submit,
            child: auth.isLoading
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Нэвтрэх'),
          ),
        ],
      ),
    );
  }
}
