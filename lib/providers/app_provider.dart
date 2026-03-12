// lib/providers/app_provider.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';
import '../services/notif_service.dart'; // NotifService + NotifOverlay
import 'package:flutter/material.dart';

class AppProvider extends ChangeNotifier {
  final _svc = FirebaseService();

  // Untuk trigger notifikasi in-app
  BuildContext? _notifContext;
  void setNotifContext(BuildContext ctx) { _notifContext = ctx; }
  final Set<int> _notifiedLow   = {};
  final Set<int> _notifiedEmpty = {};
  bool _firstBahanLoad = true;

  // ── Navigation ─────────────────────────────────────────
  String _currentPage = 'sales';
  String get currentPage => _currentPage;
  void setPage(String page) { _currentPage = page; notifyListeners(); }

  // ── Loading ─────────────────────────────────────────────
  bool _loading = true;
  bool get loading => _loading;

  // ── Data ────────────────────────────────────────────────
  List<Product>        _products       = [];
  List<Order>          _orders         = [];
  List<Order>          _todayOrders    = [];
  List<BahanBaku>      _bahanBaku      = [];
  Map<String, List<Ingredient>> _recipes = {};
  List<PurchaseOrder>  _purchaseOrders = [];
  List<StockOpname>    _opnames        = [];
  Map<String, dynamic> _settings       = {};

  List<Product>       get products       => _products;
  List<Product>       get activeProducts => _products.where((p) => p.active).toList();
  List<Order>         get orders         => _orders;
  List<BahanBaku>     get bahanBaku      => _bahanBaku;
  List<BahanBaku>     get lowStockBahan  => _bahanBaku.where((b) => b.isLow).toList();
  Map<String, List<Ingredient>> get recipes => _recipes;
  List<PurchaseOrder> get purchaseOrders => _purchaseOrders;
  List<StockOpname>   get opnames        => _opnames;

  // Settings getters
  String get tokoName       => _settings['name']             ?? 'Brewy Coffee';
  String get tokoAlamat     => _settings['alamat']           ?? '';
  String get tokoTelp       => _settings['telp']             ?? '';
  String get tokoEmail      => _settings['email']            ?? '';
  double get taxRate        => (_settings['taxRate'] as num? ?? 11).toDouble();
  bool get notifLowStock    => _settings['notifLowStock']    ?? true;
  bool get notifDailyReport => _settings['notifDailyReport'] ?? true;
  bool get notifNewOrder    => _settings['notifNewOrder']    ?? false;

  final List<StreamSubscription> _subs = [];

  // ═══════════════════════════════════════════════════════
  // INIT — dipanggil dari main.dart setelah Firebase.initializeApp()
  // ═══════════════════════════════════════════════════════
  Future<void> init() async {
    try {
      print('🔥 Firebase init starting...');
      await _svc.seedIfEmpty();
      print('✅ Seed done');
      _subs.addAll([
        _svc.productsStream().listen(
          (v) { _products = v; _loading = false; print('📦 Products: \${v.length}'); notifyListeners(); },
          onError: (e) => print('❌ Products error: \$e'),
        ),
        _svc.ordersStream().listen(
          (v) { _orders = v; notifyListeners(); },
          onError: (e) => print('❌ Orders error: \$e'),
        ),
        _svc.todayOrdersStream().listen(
          (v) { _todayOrders = v; notifyListeners(); },
          onError: (e) => print('❌ TodayOrders error: \$e'),
        ),
        _svc.bahanBakuStream().listen(
          (v) {
            _bahanBaku = v;
            if (!_firstBahanLoad) _checkLowStock(v);
            _firstBahanLoad = false;
            notifyListeners();
          },
          onError: (e) => print('❌ Bahan error: \$e'),
        ),
        _svc.recipesStream().listen(
          (v) { _recipes = v; notifyListeners(); },
          onError: (e) => print('❌ Recipes error: \$e'),
        ),
        _svc.purchaseOrdersStream().listen(
          (v) { _purchaseOrders = v; notifyListeners(); },
          onError: (e) => print('❌ PO error: \$e'),
        ),
        _svc.opnamesStream().listen(
          (v) { _opnames = v; notifyListeners(); },
          onError: (e) => print('❌ Opname error: \$e'),
        ),
        _svc.settingsStream().listen(
          (v) { _settings = v; notifyListeners(); },
          onError: (e) => print('❌ Settings error: \$e'),
        ),
      ]);
    } catch (e, stack) {
      print('❌ INIT ERROR: \$e');
      print(stack);
    }
  }

  @override
  void dispose() {
    for (final s in _subs) s.cancel();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════
  // PRODUCTS
  // ═══════════════════════════════════════════════════════
  Future<void> addProduct(Product p)    => _svc.addProduct(p);
  Future<void> updateProduct(Product p) => _svc.updateProduct(p);
  Future<void> deleteProduct(int id)    => _svc.deleteProduct(id);
  Future<void> toggleProduct(int id) {
    final p = _products.firstWhere((x) => x.id == id,
      orElse: () => Product(id: id, name: '', price: 0, cost: 0, sold: 0, category: '', imageUrl: '', stock: 0));
    return _svc.toggleProduct(id, !p.active);
  }

  // ═══════════════════════════════════════════════════════
  // CART  (lokal — tidak disimpan ke Firestore)
  // ═══════════════════════════════════════════════════════
  List<CartItem> _cart = [];
  List<CartItem> get cart        => _cart;
  int    get cartCount           => _cart.fold(0, (s, i) => s + i.qty);
  double get cartSubtotal        => _cart.fold(0.0, (s, i) => s + i.subtotal);
  double get cartTax             => cartSubtotal * (taxRate / 100);
  double get cartTotal           => cartSubtotal + cartTax;

  void addToCart(Product p) {
    final idx = _cart.indexWhere((i) => i.product.id == p.id);
    if (idx != -1) {
      _cart[idx] = _cart[idx].copyWith(qty: _cart[idx].qty + 1);
    } else {
      _cart.add(CartItem(product: p));
    }
    notifyListeners();
  }

  void removeFromCart(int productId) {
    final idx = _cart.indexWhere((i) => i.product.id == productId);
    if (idx != -1) {
      if (_cart[idx].qty > 1) {
        _cart[idx] = _cart[idx].copyWith(qty: _cart[idx].qty - 1);
      } else {
        _cart.removeAt(idx);
      }
      notifyListeners();
    }
  }

  void clearCart() { _cart.clear(); notifyListeners(); }

  int getCartQty(int productId) {
    final idx = _cart.indexWhere((i) => i.product.id == productId);
    return idx != -1 ? _cart[idx].qty : 0;
  }

  // ═══════════════════════════════════════════════════════
  // ORDERS
  // ═══════════════════════════════════════════════════════
  Future<Order> createOrder(String paymentMethod,
      {String customerName = '', String tableNo = ''}) async {
    final now = DateTime.now();
    final id  = 'INV-${now.year}${now.month.toString().padLeft(2,"0")}${now.day.toString().padLeft(2,"0")}-${now.millisecondsSinceEpoch.toString().substring(8)}';
    final order = Order(
      id: id, createdAt: now,
      items: List.from(_cart),
      total: cartSubtotal, tax: cartTax,
      paymentMethod: paymentMethod,
      customerName: customerName, tableNo: tableNo,
    );
    await _svc.createOrder(order);
    clearCart();
    return order;
  }

  // ═══════════════════════════════════════════════════════
  // BAHAN BAKU
  // ═══════════════════════════════════════════════════════
  Future<void> addBahan(BahanBaku b)    => _svc.addBahan(b);
  Future<void> updateBahan(BahanBaku b) => _svc.updateBahan(b);
  Future<void> deleteBahan(int id)      => _svc.deleteBahan(id);

  // ═══════════════════════════════════════════════════════
  // RESEP
  // ═══════════════════════════════════════════════════════
  List<Ingredient> getRecipe(int productId) =>
    _recipes[productId.toString()] ?? [];

  double getHPP(int productId) {
    final ings = getRecipe(productId);
    return ings.fold(0.0, (sum, ing) {
      final bahan = _bahanBaku.firstWhere((b) => b.name == ing.bahanName,
        orElse: () => BahanBaku(id: 0, name: '', unit: '', stock: 0, minStock: 0, price: 0, supplier: ''));
      return sum + bahan.price * ing.qty;
    });
  }

  Future<void> saveRecipe(int productId, List<Ingredient> ings) =>
    _svc.saveRecipe(productId.toString(), ings);

  // ═══════════════════════════════════════════════════════
  // PURCHASE ORDERS
  // ═══════════════════════════════════════════════════════
  Future<void> addPO(PurchaseOrder po) => _svc.addPO(po);
  Future<void> receivePO(String id)    => _svc.receivePO(id);

  // ═══════════════════════════════════════════════════════
  // STOCK OPNAME
  // ═══════════════════════════════════════════════════════
  Future<void> addOpname(StockOpname o) => _svc.addOpname(o);

  // ═══════════════════════════════════════════════════════
  // KASIR (tetap lokal)
  // ═══════════════════════════════════════════════════════
  List<Kasir> _kasirList = [
    Kasir(id: 1, name: 'Admin',        role: 'Superadmin', email: 'admin@brewy.id',  active: true),
    Kasir(id: 2, name: 'Budi Santoso', role: 'Kasir',      email: 'budi@brewy.id',   active: true),
    Kasir(id: 3, name: 'Siti Rahayu', role: 'Kasir',       email: 'siti@brewy.id',   active: false),
  ];
  List<Kasir> get kasirList => _kasirList;

  void addKasir(Kasir k)  { _kasirList.add(k); notifyListeners(); }
  void deleteKasir(int id){ _kasirList.removeWhere((k) => k.id == id); notifyListeners(); }
  void toggleKasir(int id){
    final idx = _kasirList.indexWhere((k) => k.id == id);
    if (idx != -1) { _kasirList[idx].active = !_kasirList[idx].active; notifyListeners(); }
  }

  // ═══════════════════════════════════════════════════════
  // SETTINGS
  // ═══════════════════════════════════════════════════════
  Future<void> updateSettings({
    String? name, String? alamat, String? telp, String? email, double? tax
  }) => _svc.updateSettings({
    if (name   != null) 'name':    name,
    if (alamat != null) 'alamat':  alamat,
    if (telp   != null) 'telp':    telp,
    if (email  != null) 'email':   email,
    if (tax    != null) 'taxRate': tax,
  });

  Future<void> setNotif(String key, bool value) => _svc.updateSettings({
    if (key == 'lowStock')    'notifLowStock':    value,
    if (key == 'dailyReport') 'notifDailyReport': value,
    if (key == 'newOrder')    'notifNewOrder':    value,
  });

  // ═══════════════════════════════════════════════════════
  // CHART / DASHBOARD  (dari data realtime)
  // ═══════════════════════════════════════════════════════
  int    get todayOrderCount => _todayOrders.length;
  int    get todayOrders      => _todayOrders.length;
  double get todayRevenue    => _todayOrders.fold(0.0, (s, o) => s + o.grandTotal);
  double get todayProfit     => _todayOrders.fold(0.0, (s, o) => s + _orderProfit(o));

  // Hitung profit dari cost produk
  double _orderProfit(Order o) {
    return o.items.fold(0.0, (s, item) {
      final cost = item.product.cost;
      return s + (item.product.price - cost) * item.qty;
    });
  }

  // Stats per periode
  List<Order> ordersForPeriod(String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case 'Hari Ini':
        return _orders.where((o) {
          final d = o.createdAt;
          return d.year == today.year && d.month == today.month && d.day == today.day;
        }).toList();
      case 'Bulan Ini':
        return _orders.where((o) =>
          o.createdAt.year == now.year && o.createdAt.month == now.month).toList();
      default: // Minggu Ini
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        return _orders.where((o) => o.createdAt.isAfter(weekStart.subtract(const Duration(seconds: 1)))).toList();
    }
  }

  double revenueForPeriod(String period) =>
    ordersForPeriod(period).fold(0.0, (s, o) => s + o.grandTotal);

  double profitForPeriod(String period) =>
    ordersForPeriod(period).fold(0.0, (s, o) => s + _orderProfit(o));

  int orderCountForPeriod(String period) => ordersForPeriod(period).length;

  // Persentase perubahan vs periode sebelumnya
  String revenueGrowth(String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    List<Order> prev;
    switch (period) {
      case 'Hari Ini':
        final yesterday = today.subtract(const Duration(days: 1));
        prev = _orders.where((o) {
          final d = o.createdAt;
          return d.year == yesterday.year && d.month == yesterday.month && d.day == yesterday.day;
        }).toList();
        break;
      case 'Bulan Ini':
        final lastMonth = DateTime(now.year, now.month - 1);
        prev = _orders.where((o) =>
          o.createdAt.year == lastMonth.year && o.createdAt.month == lastMonth.month).toList();
        break;
      default:
        final prevWeekStart = today.subtract(Duration(days: today.weekday + 6));
        final prevWeekEnd   = today.subtract(Duration(days: today.weekday));
        prev = _orders.where((o) =>
          o.createdAt.isAfter(prevWeekStart) && o.createdAt.isBefore(prevWeekEnd)).toList();
    }
    final cur  = revenueForPeriod(period);
    final prvT = prev.fold(0.0, (s, o) => s + o.grandTotal);
    if (prvT == 0) return cur > 0 ? '+100%' : '0%';
    final pct = ((cur - prvT) / prvT * 100).round();
    return pct >= 0 ? '+$pct%' : '$pct%';
  }

  List<ChartData> chartDataForPeriod(String period) {
    final now  = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final labels = ['Sen','Sel','Rab','Kam','Jum','Sab','Min'];

    if (period == 'Hari Ini') {
      // Per jam (0-23, tampilkan per 3 jam)
      return List.generate(8, (i) {
        final hour = i * 3;
        final total = _todayOrders
          .where((o) => o.createdAt.hour >= hour && o.createdAt.hour < hour + 3)
          .fold(0.0, (s, o) => s + o.grandTotal);
        return ChartData('${hour.toString().padLeft(2,"0")}:00', total);
      });
    } else if (period == 'Bulan Ini') {
      // Per minggu dalam bulan
      return List.generate(4, (i) {
        final weekStart = DateTime(now.year, now.month, 1 + i * 7);
        final weekEnd   = DateTime(now.year, now.month, 1 + (i + 1) * 7);
        final total = _orders
          .where((o) => o.createdAt.isAfter(weekStart) && o.createdAt.isBefore(weekEnd)
            && o.createdAt.month == now.month)
          .fold(0.0, (s, o) => s + o.grandTotal);
        return ChartData('Mg ${i+1}', total);
      });
    } else {
      // Per hari dalam minggu ini
      final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
      return days.map((day) {
        final total = _orders
          .where((o) => o.createdAt.year == day.year &&
                        o.createdAt.month == day.month &&
                        o.createdAt.day == day.day)
          .fold(0.0, (s, o) => s + o.grandTotal);
        return ChartData(labels[day.weekday - 1], total);
      }).toList();
    }
  }

  List<ChartData> get weeklyRevenue => chartDataForPeriod('Minggu Ini');
  double get weeklyTotal  => weeklyRevenue.fold(0.0, (s, d) => s + d.value);
  double get grossProfit  => profitForPeriod('Minggu Ini');

  // Cek stok rendah dan trigger notifikasi sistem
  void _checkLowStock(List<BahanBaku> bahans) {
    if (!notifLowStock) return;

    for (final b in bahans) {
      if (b.stock <= 0 && !_notifiedEmpty.contains(b.id)) {
        _notifiedEmpty.add(b.id);
        _notifiedLow.remove(b.id);
        NotifService.showOutOfStock(b.name);
        // Juga tampilkan in-app overlay kalau context tersedia
        if (_notifContext != null && _notifContext!.mounted)
          NotifOverlay.showOutOfStock(_notifContext!, b.name);
      } else if (b.isLow && b.stock > 0 && !_notifiedLow.contains(b.id)) {
        _notifiedLow.add(b.id);
        NotifService.showLowStock(b.name, b.stock, b.unit);
        if (_notifContext != null && _notifContext!.mounted)
          NotifOverlay.showLowStock(_notifContext!, b.name, b.stock, b.unit);
      } else if (!b.isLow && b.stock > 0) {
        _notifiedLow.remove(b.id);
        _notifiedEmpty.remove(b.id);
      }
    }
  }

  // Void order
  Future<void> voidOrder(Order order) async {
    await _svc.voidOrder(order);
  }
}
