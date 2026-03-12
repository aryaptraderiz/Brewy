// lib/screens/settings/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../models/user_model.dart';
import '../../widgets/shared_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _saved = false;
  late TextEditingController _nameCtrl;
  late TextEditingController _alamatCtrl;
  late TextEditingController _telpCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _taxCtrl;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>();
    _nameCtrl   = TextEditingController(text: p.tokoName);
    _alamatCtrl = TextEditingController(text: p.tokoAlamat);
    _telpCtrl   = TextEditingController(text: p.tokoTelp);
    _emailCtrl  = TextEditingController(text: p.tokoEmail);
    _taxCtrl    = TextEditingController(text: p.taxRate.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _alamatCtrl.dispose();
    _telpCtrl.dispose(); _emailCtrl.dispose(); _taxCtrl.dispose();
    super.dispose();
  }

  void _save(AppProvider p) {
    p.updateSettings(
      name: _nameCtrl.text, alamat: _alamatCtrl.text,
      telp: _telpCtrl.text, email: _emailCtrl.text,
      tax: double.tryParse(_taxCtrl.text),
    );
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p    = context.watch<AppProvider>();
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn || !auth.user!.isSuperadmin) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.lock_rounded, size: 36, color: AppColors.red)),
            const SizedBox(height: 16),
            const Text('Akses Ditolak',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 8),
            const Text('Hanya Superadmin yang dapat\nmengakses halaman ini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSub)),
          ])));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Pengaturan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
          const Text('Konfigurasi aplikasi kasir Anda',
            style: TextStyle(fontSize: 12, color: AppColors.textSub)),
          const SizedBox(height: 20),

          // Saved notification
          AnimatedSlide(
            offset: _saved ? Offset.zero : const Offset(0, -0.5),
            duration: const Duration(milliseconds: 300),
            child: AnimatedOpacity(
              opacity: _saved ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.greenLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.green.withOpacity(0.3))),
                child: Row(children: [
                  const Icon(Icons.check_circle, color: AppColors.green, size: 18),
                  const SizedBox(width: 8),
                  const Text('Pengaturan berhasil disimpan!',
                    style: TextStyle(fontSize: 13, color: AppColors.green, fontWeight: FontWeight.w600)),
                ])))),

          // Profil Toko
          _Section(
            title: '🏪 Profil Toko',
            child: Column(children: [
              AppInput(label: 'Nama Toko', hint: 'Brewy Coffee', controller: _nameCtrl),
              const SizedBox(height: 12),
              AppInput(label: 'Alamat', hint: 'Jl. Raya No.1, Bandung', controller: _alamatCtrl),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: AppInput(label: 'No. Telepon', hint: '022-1234567',
                  controller: _telpCtrl, keyboardType: TextInputType.phone)),
                const SizedBox(width: 12),
                Expanded(child: AppInput(label: 'Email', hint: 'admin@brewy.id',
                  controller: _emailCtrl, keyboardType: TextInputType.emailAddress)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                SizedBox(width: 200,
                  child: AppInput(label: 'Persentase Pajak (%)', hint: '11',
                    controller: _taxCtrl, keyboardType: TextInputType.number)),
              ]),
            ])),
          const SizedBox(height: 16),

          // Manajemen Kasir — Firebase Auth
          _Section(
            title: '👥 Manajemen Pengguna',
            action: '+ Tambah Pengguna',
            onAction: () => _showAddUserModal(context),
            child: StreamBuilder<List<BrewyUser>>(
              stream: AuthService().usersStream(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: AppColors.accent)));
                }
                final users = snap.data ?? [];
                if (users.isEmpty) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Belum ada pengguna',
                      style: TextStyle(color: AppColors.textFaint))));
                }
                return Column(children: users.asMap().entries.map((e) {
                  final u = e.value;
                  final isLast = e.key == users.length - 1;
                  final isMe = u.uid == auth.user?.uid;
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: isLast ? null : const Border(
                        bottom: BorderSide(color: AppColors.border2))),
                    child: Row(children: [
                      // Avatar
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: _roleColor(u.role).withOpacity(0.15),
                          shape: BoxShape.circle),
                        child: Center(child: Text(
                          u.name.isNotEmpty ? u.name[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800,
                            color: _roleColor(u.role))))),
                      const SizedBox(width: 12),
                      // Info
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(u.name,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
                          if (isMe) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.accentLight,
                                borderRadius: BorderRadius.circular(6)),
                              child: const Text('Anda',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.accent))),
                          ],
                        ]),
                        Text(u.email,
                          style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
                      ])),
                      // Role badge
                      _RoleBadge(role: u.role),
                      const SizedBox(width: 8),
                      // Status toggle
                      if (!isMe)
                        GestureDetector(
                          onTap: () => _toggleUser(u),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: u.active ? AppColors.greenLight : AppColors.redLight,
                              borderRadius: BorderRadius.circular(20)),
                            child: Text(u.active ? 'Aktif' : 'Nonaktif',
                              style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700,
                                color: u.active ? AppColors.green : AppColors.red)))),
                      // Actions
                      if (!isMe) ...[
                        const SizedBox(width: 4),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textSub),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onSelected: (val) => _handleUserAction(val, u),
                          itemBuilder: (_) => [
                            _menuItem('edit_role', Icons.manage_accounts_rounded, 'Ubah Role', AppColors.accent),
                            _menuItem('reset_pass', Icons.lock_reset_rounded, 'Reset Password', AppColors.orange),
                            if (!isMe)
                              _menuItem('delete', Icons.delete_outline, 'Hapus Akun', AppColors.red),
                          ]),
                      ],
                    ]));
                }).toList());
              })),
          const SizedBox(height: 16),

          // Notifikasi
          _Section(
            title: '🔔 Notifikasi',
            child: Column(children: [
              _NotifToggle(
                title: 'Peringatan Stok Menipis',
                desc: 'Notifikasi ketika stok bahan baku di bawah minimum',
                value: p.notifLowStock,
                onChanged: (v) => p.setNotif('lowStock', v)),
              const Divider(color: AppColors.border2),
              _NotifToggle(
                title: 'Laporan Harian Otomatis',
                desc: 'Kirim ringkasan penjualan setiap akhir hari',
                value: p.notifDailyReport,
                onChanged: (v) => p.setNotif('dailyReport', v)),
              const Divider(color: AppColors.border2),
              _NotifToggle(
                title: 'Notifikasi Order Baru',
                desc: 'Bunyi notifikasi saat ada order masuk',
                value: p.notifNewOrder,
                onChanged: (v) => p.setNotif('newOrder', v)),
            ])),
          const SizedBox(height: 16),

          // App info
          _Section(
            title: 'ℹ️ Informasi Aplikasi',
            child: Column(children: [
              _InfoRow('Versi Aplikasi', '1.0.0'),
              _InfoRow('Platform', 'Flutter'),
              _InfoRow('Database', 'Firebase Firestore'),
              _InfoRow('Developer', 'Brewy Tech'),
              _InfoRow('Login sebagai', '${auth.user?.name} (${auth.user?.role})'),
            ])),
          const SizedBox(height: 24),

          // Save button
          SizedBox(
            width: 220,
            child: ElevatedButton.icon(
              onPressed: () => _save(p),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Simpan Pengaturan',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
          const SizedBox(height: 8),

          // Logout button
          SizedBox(
            width: 220,
            child: OutlinedButton.icon(
              onPressed: () => auth.signOut(),
              icon: const Icon(Icons.logout_rounded, size: 18, color: AppColors.red),
              label: const Text('Keluar',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.red)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: AppColors.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
        ])));
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'superadmin': return AppColors.accent;
      case 'admin':      return AppColors.green;
      default:           return AppColors.orange;
    }
  }

  PopupMenuItem<String> _menuItem(String val, IconData icon, String label, Color color) {
    return PopupMenuItem(
      value: val,
      child: Row(children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600)),
      ]));
  }

  Future<void> _toggleUser(BrewyUser u) async {
    try {
      await AuthService().toggleUser(u.uid, !u.active);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e'), backgroundColor: AppColors.red));
    }
  }

  void _handleUserAction(String action, BrewyUser u) {
    switch (action) {
      case 'edit_role': _showEditRoleModal(u); break;
      case 'reset_pass': _showResetPassModal(u); break;
      case 'delete': _confirmDelete(u); break;
    }
  }

  void _showAddUserModal(BuildContext context) {
    final nameCtrl  = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl  = TextEditingController();
    String role = 'kasir';
    bool loading = false;
    String? error;

    showDialog(context: context, builder: (_) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Tambah Pengguna Baru',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (error != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.error_outline, color: AppColors.red, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(error!, style: const TextStyle(fontSize: 12, color: AppColors.red))),
              ])),
            const SizedBox(height: 12),
          ],
          _ModalField('Nama Lengkap', nameCtrl, Icons.person_outline),
          const SizedBox(height: 12),
          _ModalField('Email', emailCtrl, Icons.email_outlined, type: TextInputType.emailAddress),
          const SizedBox(height: 12),
          _ModalField('Password', passCtrl, Icons.lock_outline, obscure: true),
          const SizedBox(height: 12),
          // Role selector
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Role', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSub)),
            const SizedBox(height: 8),
            Row(children: ['kasir','admin','superadmin'].map((r) => Expanded(
              child: GestureDetector(
                onTap: () => setS(() => role = r),
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: role == r ? _roleColorStatic(r) : AppColors.bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: role == r ? _roleColorStatic(r) : AppColors.border)),
                  child: Text(_roleLabel(r),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: role == r ? Colors.white : AppColors.textSub)))))).toList()),
          ]),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: loading ? null : () async {
              if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                setS(() => error = 'Semua field wajib diisi.');
                return;
              }
              if (passCtrl.text.length < 6) {
                setS(() => error = 'Password minimal 6 karakter.');
                return;
              }
              setS(() { loading = true; error = null; });
              try {
                await AuthService().createKasir(
                  emailCtrl.text.trim(), passCtrl.text, nameCtrl.text.trim(), role);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Pengguna berhasil ditambahkan!'),
                    backgroundColor: AppColors.green));
                }
              } catch (e) {
                String msg = 'Gagal membuat akun.';
                if (e.toString().contains('email-already-in-use')) msg = 'Email sudah terdaftar.';
                setS(() { error = msg; loading = false; });
              }
            },
            child: loading
              ? const SizedBox(width: 16, height: 16,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('+ Tambah', style: TextStyle(fontWeight: FontWeight.w700))),
        ])));
  }

  void _showEditRoleModal(BrewyUser u) {
    String selectedRole = u.role;
    showDialog(context: context, builder: (_) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Ubah Role — ${u.name}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: ['kasir','admin','superadmin'].map((r) => Expanded(
            child: GestureDetector(
              onTap: () => setS(() => selectedRole = r),
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selectedRole == r ? _roleColorStatic(r) : AppColors.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selectedRole == r ? _roleColorStatic(r) : AppColors.border)),
                child: Text(_roleLabel(r),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: selectedRole == r ? Colors.white : AppColors.textSub)))
            ))).toList()),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              await AuthService().updateRole(u.uid, selectedRole);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w700))),
        ])));
  }

  void _showResetPassModal(BrewyUser u) {
    final passCtrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('Reset Password — ${u.name}',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Masukkan password baru untuk pengguna ini.',
          style: TextStyle(fontSize: 13, color: AppColors.textSub)),
        const SizedBox(height: 12),
        _ModalField('Password Baru', passCtrl, Icons.lock_outline, obscure: true),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            if (passCtrl.text.length < 6) return;
            // Firebase Admin SDK diperlukan untuk reset password user lain
            // Untuk sekarang tampilkan info
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Fitur reset password butuh Firebase Admin SDK'),
              backgroundColor: AppColors.orange));
          },
          child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w700))),
      ]));
  }

  void _confirmDelete(BrewyUser u) {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Hapus Pengguna?',
        style: TextStyle(fontWeight: FontWeight.w800)),
      content: Text('Akun "${u.name}" akan dihapus dari Firestore.\nAkun Firebase Auth masih ada dan perlu dihapus manual di console.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            await AuthService().deleteUserDoc(u.uid);
            if (mounted) Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
          child: const Text('Hapus')),
      ]));
  }

  Color _roleColorStatic(String role) {
    switch (role) {
      case 'superadmin': return AppColors.accent;
      case 'admin':      return AppColors.green;
      default:           return AppColors.orange;
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'superadmin': return 'Super\nAdmin';
      case 'admin':      return 'Admin';
      default:           return 'Kasir';
    }
  }
}

// ─── Role Badge ───────────────────────────────────────────
class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});
  @override
  Widget build(BuildContext context) {
    Color color; Color bg; String label;
    switch (role) {
      case 'superadmin': color = AppColors.accent; bg = AppColors.accentLight; label = 'Superadmin'; break;
      case 'admin':      color = AppColors.green;  bg = AppColors.greenLight;  label = 'Admin'; break;
      default:           color = AppColors.orange; bg = AppColors.orangeLight; label = 'Kasir';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)));
  }
}

// ─── Modal Field ──────────────────────────────────────────
class _ModalField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final IconData icon;
  final TextInputType type;
  final bool obscure;
  const _ModalField(this.label, this.ctrl, this.icon, {
    this.type = TextInputType.text, this.obscure = false});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    keyboardType: type,
    obscureText: obscure,
    style: const TextStyle(fontSize: 14),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true, fillColor: AppColors.bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)));
}

// ─── Section Widget ───────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  final String? action;
  final VoidCallback? onAction;
  const _Section({required this.title, required this.child, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text)),
        if (action != null) TextButton.icon(
          onPressed: onAction,
          icon: const Icon(Icons.add, size: 14),
          label: Text(action!, style: const TextStyle(fontSize: 12)),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.accent,
            backgroundColor: AppColors.accentLight,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)))),
      ]),
      const SizedBox(height: 16),
      child,
    ]));
}

class _NotifToggle extends StatelessWidget {
  final String title, desc;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _NotifToggle({required this.title, required this.desc, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
      ])),
      Switch(value: value, onChanged: onChanged,
        activeColor: AppColors.accent,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
    ]));
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
    ]));
}
