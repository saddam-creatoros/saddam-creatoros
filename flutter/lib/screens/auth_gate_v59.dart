import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/mvp_api_v59.dart';
import '../design/creatoros_design_system.dart';
import 'creator_hub.dart';

class AuthGateV59 extends StatefulWidget {
  const AuthGateV59({super.key});
  @override
  State<AuthGateV59> createState() => _AuthGateV59State();
}

class _AuthGateV59State extends State<AuthGateV59> {
  final api = MvpApiV59();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool loading = true;
  bool register = false;
  bool showPassword = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('creatoros_token');
    if (t != null) {
      api.token = t;
      try {
        await api.me();
        if (mounted) setState(() => loading = false);
        return;
      } catch (_) {
        await p.remove('creatoros_token');
      }
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => error = null);

    final e = email.text.trim().toLowerCase();
    if (!e.contains('@') || !e.contains('.')) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }
    if (password.text.length < 8) {
      setState(() => error = 'Password must be at least 8 characters.');
      return;
    }
    if (register && name.text.trim().isEmpty) {
      setState(() => error = 'Enter your name.');
      return;
    }

    setState(() => loading = true);
    try {
      final r = register
          ? await api.register(e, password.text, name.text.trim())
          : await api.login(e, password.text);
      api.token = r['token']?.toString();
      if (api.token == null) throw Exception('Authentication failed.');
      final p = await SharedPreferences.getInstance();
      await p.setString('creatoros_token', api.token!);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const CreatorHub()),
      );
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceFirst('Exception: ', '');
      final message = switch (raw) {
        'EMAIL_EXISTS' => 'This email is already registered. Sign in instead.',
        'INVALID_CREDENTIALS' => 'Email or password is incorrect.',
        'EMAIL_AND_8_CHAR_PASSWORD_REQUIRED' =>
          'Enter a valid email and a password of at least 8 characters.',
        _ => raw.isEmpty ? 'Something went wrong. Please try again.' : raw,
      };
      setState(() => error = message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading && api.token != null) {
      return const Scaffold(
        backgroundColor: CreatorOSDesign.bg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: CreatorOSDesign.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: CreatorOSDesign.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: CreatorOSDesign.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: CreatorOSDesign.surface3,
                            border: Border.all(color: CreatorOSDesign.border),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Center(
                            child: Text(
                              'C',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: CreatorOSDesign.text,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('CreatorOS',
                                style: TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.w900)),
                            Text('Create. Enhance. Share.',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: CreatorOSDesign.muted)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: _modeButton('Sign in', !register,
                              () => setState(() => register = false)),
                        ),
                        Expanded(
                          child: _modeButton('Create account', register,
                              () => setState(() => register = true)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (register) ...[
                      TextField(
                        controller: name,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 13),
                    ],
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: password,
                      obscureText: !showPassword,
                      onSubmitted: (_) => loading ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: showPassword ? 'Hide password' : 'Show password',
                          onPressed: () =>
                              setState(() => showPassword = !showPassword),
                          icon: Icon(showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error.withOpacity(.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: loading ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(register ? 'Create account' : 'Sign in'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      register
                          ? 'Create your CreatorOS workspace.'
                          : 'Sign in to continue to your CreatorOS workspace.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: CreatorOSDesign.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeButton(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? CreatorOSDesign.violet : CreatorOSDesign.border,
              width: active ? 2 : 1,
            ),
          ),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              color: active ? Colors.white : CreatorOSDesign.muted,
            )),
      ),
    );
  }
}
