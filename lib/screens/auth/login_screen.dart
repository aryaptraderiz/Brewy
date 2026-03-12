// lib/screens/auth/login_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _obscure    = true;
  bool _loading    = false;

  @override
  void dispose() { _emailCtrl.dispose(); _passCtrl.dispose(); super.dispose(); }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) return;
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    await auth.signIn(email, pass);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(children: [
            // Logo
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.local_cafe_rounded, color: Colors.white, size: 34)),
            const SizedBox(height: 16),
            const Text('Brewy POS',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 6),
            const Text('Masuk untuk melanjutkan',
              style: TextStyle(fontSize: 14, color: AppColors.textSub)),
            const SizedBox(height: 36),

            // Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Email
                const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                const SizedBox(height: 6),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'nama@brewy.id',
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 18, color: AppColors.textFaint))),
                const SizedBox(height: 16),
                // Password
                const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                const SizedBox(height: 6),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  style: const TextStyle(fontSize: 14),
                  onSubmitted: (_) => _login(),
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.textFaint),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 18, color: AppColors.textFaint),
                      onPressed: () => setState(() => _obscure = !_obscure)))),
                // Error
                if (auth.error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.redLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.red.withOpacity(0.2))),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.red),
                      const SizedBox(width: 8),
                      Expanded(child: Text(auth.error!, style: const TextStyle(fontSize: 13, color: AppColors.red))),
                    ])),
                ],
                const SizedBox(height: 20),
                // Login button
                SizedBox(height: 46,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Masuk', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
              ])),
            const SizedBox(height: 16),
            // Register
            GestureDetector(
              onTap: () => _showRegister(context),
              child: RichText(text: const TextSpan(
                text: 'Belum punya akun? ',
                style: TextStyle(fontSize: 13, color: AppColors.textSub),
                children: [TextSpan(
                  text: 'Daftar di sini',
                  style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700))]))),
          ])))));
  }

  void _showRegister(BuildContext context) {
    final nameCtrl  = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl  = TextEditingController();
    bool loading = false;
    bool obscure = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            const Text('Buat Akun', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Akun baru akan terdaftar sebagai Kasir',
              style: TextStyle(fontSize: 13, color: AppColors.textSub)),
            const SizedBox(height: 20),
            const Text('Nama Lengkap', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: nameCtrl, style: const TextStyle(fontSize: 14),
              decoration: const InputDecoration(hintText: 'Nama kasir',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 18, color: AppColors.textFaint))),
            const SizedBox(height: 14),
            const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress,
              style: const TextStyle(fontSize: 14),
              decoration: const InputDecoration(hintText: 'email@brewy.id',
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 18, color: AppColors.textFaint))),
            const SizedBox(height: 14),
            const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: passCtrl, obscureText: obscure,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(hintText: '••••••••',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.textFaint),
                suffixIcon: IconButton(
                  icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 18, color: AppColors.textFaint),
                  onPressed: () => setS(() => obscure = !obscure)))),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, height: 46,
              child: ElevatedButton(
                onPressed: loading ? null : () async {
                  if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) return;
                  setS(() => loading = true);
                  try {
                    await context.read<AuthProvider>().register(
                      nameCtrl.text.trim(), emailCtrl.text.trim(), passCtrl.text.trim());
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    setS(() => loading = false);
                    if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
                  }
                },
                child: loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Buat Akun', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
          ])))));
  }
}
