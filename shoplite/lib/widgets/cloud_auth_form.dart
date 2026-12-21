// Лаборатори 6 — Даалгавар F1. Firebase-ийн нэвтрэх / бүртгүүлэх форм.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/validators.dart';
import '../providers/cloud_auth_provider.dart';

enum _Mode { signIn, register }

/// Firebase-ийн нэвтрэх / бүртгүүлэх форм (Лаб 6).
///
/// /account болон /login-ийн «Үүлэн бүртгэл» таб хоёулаа ашиглана.
/// Амжилттай бол [onSuccess] дуудагдана (/login үүгээр [from] руу шилжинэ);
/// /account-д null — CloudAuthProvider мэдэгдэж, дэлгэц өөрөө шилжинэ.
class CloudAuthForm extends StatefulWidget {
  const CloudAuthForm({super.key, this.onSuccess});

  final VoidCallback? onSuccess;

  @override
  State<CloudAuthForm> createState() => _CloudAuthFormState();
}

class _CloudAuthFormState extends State<CloudAuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  _Mode _mode = _Mode.signIn;
  bool _obscure = true;

  bool get _isRegister => _mode == _Mode.register;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    // TODO F1. _isRegister бол context.read<CloudAuthProvider>().register(нэр, и-мэйл, нууц үг),
    // үгүй бол signIn(и-мэйл, нууц үг). Үр дүнг (true / false) ok-д хадгална.
    final auth = context.read<CloudAuthProvider>();
    final ok = _isRegister
        ? await auth.register(_name.text, _email.text, _password.text)
        : await auth.signIn(_email.text, _password.text);
    // Амжилттай бол CloudAuthProvider мэдэгдэж, AccountScreen өөрөө
    // нэвтэрсэн харагдац руу шилжинэ — navigation хэрэггүй.
    if (ok && mounted) widget.onSuccess?.call();
  }

  Future<void> _resetPassword() async {
    final messenger = ScaffoldMessenger.of(context);
    if (validateEmail(_email.text) != null) {
      messenger.showSnackBar(const SnackBar(content: Text('Эхлээд и-мэйлээ зөв оруулна уу')));
      return;
    }
    final ok = await context.read<CloudAuthProvider>().sendPasswordReset(_email.text);
    if (ok) messenger.showSnackBar(const SnackBar(content: Text('Нууц үг сэргээх холбоосыг илгээлээ')));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<CloudAuthProvider>();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Firebase бүртгэлээр нэвтэрвэл захиалга, дуртай бараа тань үүлэнд хадгалагдаж, '
            'бусад төхөөрөмжөөс харагдана.',
          ),
          const SizedBox(height: 16),
          SegmentedButton<_Mode>(
            segments: const [
              ButtonSegment(value: _Mode.signIn, label: Text('Нэвтрэх'), icon: Icon(Icons.login)),
              ButtonSegment(value: _Mode.register, label: Text('Бүртгүүлэх'), icon: Icon(Icons.person_add_alt)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) {
              auth.clearError();
              setState(() => _mode = s.first);
            },
          ),
          const SizedBox(height: 24),
          if (_isRegister) ...[
            TextFormField(
              key: const Key('account-name'),
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Нэр',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: validateName,
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            key: const Key('account-email'),
            controller: _email,
            decoration: const InputDecoration(
              labelText: 'И-мэйл',
              prefixIcon: Icon(Icons.email_outlined),
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: validateEmail,
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('account-password'),
            controller: _password,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Нууц үг',
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Харуулах' : 'Нуух',
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            textInputAction: _isRegister ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: _isRegister ? null : (_) => _submit(),
            validator: validatePassword,
          ),
          if (_isRegister) ...[
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('account-confirm'),
              controller: _confirm,
              obscureText: _obscure,
              decoration: const InputDecoration(
                labelText: 'Нууц үг давтах',
                prefixIcon: Icon(Icons.lock_reset),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              // TODO F1. _password.text-тэй таарахгүй бол 'Нууц үг таарахгүй байна'
              validator: (v) => v != _password.text ? 'Нууц үг таарахгүй байна' : null,
            ),
          ],
          if (auth.error != null) ...[
            const SizedBox(height: 16),
            Text(auth.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('account-submit'),
            onPressed: auth.isLoading ? null : _submit,
            child: auth.isLoading
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_isRegister ? 'Бүртгүүлэх' : 'Нэвтрэх'),
          ),
          if (!_isRegister)
            TextButton(onPressed: auth.isLoading ? null : _resetPassword, child: const Text('Нууц үгээ мартсан')),
        ],
      ),
    );
  }
}
