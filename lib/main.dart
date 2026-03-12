// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'providers/app_provider.dart';
import 'providers/auth_provider.dart';
import 'services/notif_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/sales/sales_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/inventory/inventory_screen.dart';
import 'screens/products/products_screen.dart';
import 'screens/report/report_screen.dart';
import 'screens/settings/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotifService.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MultiProvider(providers: [
    ChangeNotifierProvider(create: (_) => AuthProvider()),
    ChangeNotifierProvider(create: (_) => AppProvider()..init()),
  ], child: const BrewyApp()));
}

class BrewyApp extends StatelessWidget {
  const BrewyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Brewy POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const _Root(),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final app  = context.watch<AppProvider>();

    if (!auth.isLoggedIn) return const LoginScreen();

    if (app.loading) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.accent),
            const SizedBox(height: 16),
            Text('Memuat data...', style: TextStyle(fontSize: 14, color: AppColors.textSub)),
          ])));
    }

    // Set context untuk notifikasi stok
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().setNotifContext(context);
    });

    if (auth.user!.isKasir) return const _KasirShell();

    return LayoutBuilder(builder: (ctx, constraints) {
      return constraints.maxWidth >= 720
        ? const _TabletShell()
        : const _PhoneShell();
    });
  }
}

// ─── Kasir Shell ──────────────────────────────────────────
class _KasirShell extends StatefulWidget {
  const _KasirShell();
  @override State<_KasirShell> createState() => _KasirShellState();
}
class _KasirShellState extends State<_KasirShell> {
  int _idx = 0;
  static const _pages = [SalesScreen(), DashboardScreen()];
  static const _items = [
    BottomNavigationBarItem(icon: Icon(Icons.point_of_sale_rounded), label: 'Kasir'),
    BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded),     label: 'Dashboard'),
  ];
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Row(children: [
          Container(width: 28, height: 28,
            decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.local_cafe, color: Colors.white, size: 16)),
          const SizedBox(width: 8),
          const Text('Brewy POS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
          const Spacer(),
          Text(auth.user?.name ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
          const SizedBox(width: 8),
          _RoleBadge('kasir'),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textSub),
            onPressed: () => auth.signOut(),
            tooltip: 'Keluar'),
        ]),
      body: SafeArea(child: _pages[_idx]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textFaint,
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        backgroundColor: AppColors.white,
        elevation: 8,
        items: _items,
      ),
    );
  }
}

// ─── Phone Shell ──────────────────────────────────────────
class _PhoneShell extends StatefulWidget {
  const _PhoneShell();
  @override State<_PhoneShell> createState() => _PhoneShellState();
}
class _PhoneShellState extends State<_PhoneShell> {
  int _idx = 0;
  static const _pages = [
    SalesScreen(), DashboardScreen(), InventoryScreen(),
    ProductsScreen(), ReportScreen(), SettingsScreen(),
  ];
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final app  = context.watch<AppProvider>();
    final isSuperadmin = auth.user?.isSuperadmin ?? false;
    final lowCount = app.lowStockBahan.length;

    final pages = isSuperadmin ? _pages : _pages.take(5).toList();
    final currentIdx = _idx >= pages.length ? 0 : _idx;

    BottomNavigationBarItem _item(IconData icon, String label, {int badge = 0}) {
      return BottomNavigationBarItem(
        label: label,
        icon: badge > 0
          ? Stack(clipBehavior: Clip.none, children: [
              Icon(icon),
              Positioned(top: -4, right: -6,
                child: Container(
                  width: 16, height: 16,
                  decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                  child: Center(child: Text('$badge',
                    style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w800))))),
            ])
          : Icon(icon));
    }

    final items = [
      _item(Icons.point_of_sale_rounded, 'Kasir'),
      _item(Icons.dashboard_rounded,     'Dashboard'),
      _item(Icons.inventory_2_rounded,   'Inventaris', badge: lowCount),
      _item(Icons.local_cafe_rounded,    'Produk'),
      _item(Icons.bar_chart_rounded,     'Laporan'),
      if (isSuperadmin) _item(Icons.settings_rounded, 'Setelan'),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Row(children: [
          Container(width: 28, height: 28,
            decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.local_cafe, color: Colors.white, size: 16)),
          const SizedBox(width: 8),
          const Text('Brewy POS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
          const Spacer(),
          _RoleBadge(auth.user?.role ?? ''),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textSub, size: 20),
            onPressed: () => auth.signOut(),
            tooltip: 'Keluar'),
        ]),
      body: SafeArea(child: pages[currentIdx]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIdx,
        onTap: (i) => setState(() => _idx = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textFaint,
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        backgroundColor: AppColors.white,
        elevation: 8,
        items: items,
      ),
    );
  }
}

// ─── Tablet Shell ─────────────────────────────────────────
class _TabletShell extends StatefulWidget {
  const _TabletShell();
  @override State<_TabletShell> createState() => _TabletShellState();
}
class _TabletShellState extends State<_TabletShell> {
  int _idx = 0;
  static const _pages = [
    SalesScreen(), DashboardScreen(), InventoryScreen(),
    ProductsScreen(), ReportScreen(), SettingsScreen(),
  ];
  static const _navItems = [
    (Icons.point_of_sale_rounded,  'Kasir'),
    (Icons.dashboard_rounded,      'Dashboard'),
    (Icons.inventory_2_rounded,    'Inventaris'),
    (Icons.local_cafe_rounded,     'Produk'),
    (Icons.bar_chart_rounded,      'Laporan'),
    (Icons.settings_rounded,       'Setelan'),
  ];
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(child: Row(children: [
        Container(
          width: 64,
          color: AppColors.sidebar,
          child: Column(children: [
            const SizedBox(height: 16),
            Container(width: 36, height: 36,
              decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.local_cafe, color: Colors.white, size: 20)),
            const SizedBox(height: 20),
            ..._navItems.asMap().entries.where((e) {
              if (e.key == 5 && !(auth.user?.isSuperadmin ?? false)) return false;
              return true;
            }).map((e) {
              final isActive = _idx == e.key;
              return GestureDetector(
                onTap: () => setState(() => _idx = e.key),
                child: Container(
                  width: 48, height: 48,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.accent.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12)),
                  child: Tooltip(message: e.value.$2,
                    child: Icon(e.value.$1,
                      color: isActive ? AppColors.accent : AppColors.textFaint, size: 22))));
            }),
            const Spacer(),
            Tooltip(message: auth.user?.name ?? '',
              child: GestureDetector(
                onTap: () => auth.signOut(),
                child: Container(
                  width: 48, height: 48,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.redLight,
                    borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.logout_rounded, color: AppColors.red, size: 20)))),
          ])),
        Expanded(child: _pages[_idx]),
      ])),
    );
  }
}

// ─── Role Badge ───────────────────────────────────────────
class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge(this.role);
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
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)));
  }
}
