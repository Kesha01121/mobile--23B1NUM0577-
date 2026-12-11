// Лаборатори 4 — Даалгавар E3. Нэвтрэх нэрийн талбар жишээ болгон бэлэн; үлдсэнийг бичнэ.

// ignore_for_file: unused_field, unused_element, unused_import, unused_local_variable, prefer_final_fields
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/validators.dart';
import '../providers/auth_provider.dart';

/// /login — нэвтрэх форм. Амжилттай бол [from] зам руу (байхгүй бол /profile).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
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

  /// E3a. Илгээх:
  ///  1) FocusScope.of(context).unfocus() — гарыг хаах
  ///  2) _formKey.currentState!.validate() false бол зогсох
  ///  3) `context.read<AuthProvider>().login(_username.text, _password.text)`-ийг await
  ///  4) амжилттай БӨГӨӨД mounted бол context.go(widget.from ?? '/profile')
  Future<void> _submit() async {
    // TODO E3a
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthProvider>().login(_username.text, _password.text);
    if (ok && mounted) context.go(widget.from ?? '/profile');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Нэвтрэх')),
      body: Form(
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
            // TODO E3b: Нууц үгийн талбар — key: const Key('login-password'), controller: _password,
            //   obscureText: _obscure, labelText: 'Нууц үг', suffixIcon: IconButton (харуулах / нуух),
            //   textInputAction: TextInputAction.done, onFieldSubmitted: (_) => _submit(),
            //   validator: validatePassword
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('login-password'),
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Нууц үг',
                helperText: 'Туршилтын нууц үг: emilyspass',
                prefixIcon: const Icon(Icons.lock_outline),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Харуулах' : 'Нуух',
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              validator: validatePassword,
            ),
            //
            // TODO E3c: auth.error != null үед алдааны текст —
            //   Text(auth.error!, key: const Key('login-error'), style: ...colorScheme.error)
            if (auth.error != null) ...[
              const SizedBox(height: 16),
              Text(
                auth.error!,
                key: const Key('login-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            //
            // TODO E3d: Нэвтрэх товч — FilledButton(key: const Key('login-submit'),
            //   onPressed: auth.isLoading ? null : _submit, child: ачаалж байвал жижиг
            //   CircularProgressIndicator, үгүй бол Text('Нэвтрэх'))
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('login-submit'),
              onPressed: auth.isLoading ? null : _submit,
              child: auth.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Нэвтрэх'),
            ),
          ],
        ),
      ),
    );
  }
}
