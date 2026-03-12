// lib/services/firebase_service.dart
// Semua interaksi dengan Firestore ada di sini (Service Layer)
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models/models.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._();
  factory FirebaseService() => _instance;
  FirebaseService._();

  final _db = FirebaseFirestore.instance;

  // ── Koleksi ─────────────────────────────────────────────
  CollectionReference get _products    => _db.collection('products');
  CollectionReference get _orders      => _db.collection('orders');
  CollectionReference get _bahan       => _db.collection('bahan_baku');
  CollectionReference get _recipes     => _db.collection('recipes');
  CollectionReference get _po          => _db.collection('purchase_orders');
  CollectionReference get _opnames     => _db.collection('stock_opnames');
  CollectionReference get _settings    => _db.collection('settings');

  // ════════════════════════════════════════════════════════
  // PRODUCTS
  // ════════════════════════════════════════════════════════
  Stream<List<Product>> productsStream() {
    return _products.orderBy('name').snapshots().map((snap) =>
      snap.docs.map((d) => Product.fromFirestore(d)).toList());
  }

  Future<void> addProduct(Product p) =>
    _products.doc(p.id.toString()).set(p.toFirestore());

  Future<void> updateProduct(Product p) =>
    _products.doc(p.id.toString()).update(p.toFirestore());

  Future<void> deleteProduct(int id) =>
    _products.doc(id.toString()).delete();

  Future<void> toggleProduct(int id, bool active) =>
    _products.doc(id.toString()).update({'active': active});

  Future<void> incrementSold(int productId, int qty) =>
    _products.doc(productId.toString()).update({
      'sold': FieldValue.increment(qty),
      'stock': FieldValue.increment(-qty),
    });

  // ════════════════════════════════════════════════════════
  // ORDERS  –  realtime stream untuk dashboard & laporan
  // ════════════════════════════════════════════════════════
  Stream<List<Order>> ordersStream() {
    return _orders
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((snap) => snap.docs.map((d) => Order.fromFirestore(d)).toList());
  }

  /// Stream khusus hari ini untuk dashboard
  Stream<List<Order>> todayOrdersStream() {
    final start = DateTime.now();
    final startOfDay = DateTime(start.year, start.month, start.day);
    return _orders
      .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map((d) => Order.fromFirestore(d)).toList());
  }

  Future<String> createOrder(Order order) async {
    await _orders.doc(order.id).set(order.toFirestore());
    // Update sold & stock per produk dalam satu batch
    final batch = _db.batch();
    for (final item in order.items) {
      batch.update(
        _products.doc(item.product.id.toString()),
        {
          'sold':  FieldValue.increment(item.qty),
          'stock': FieldValue.increment(-item.qty),
        });
    }
    await batch.commit();
    return order.id;
  }

  // ════════════════════════════════════════════════════════
  // BAHAN BAKU
  // ════════════════════════════════════════════════════════
  Stream<List<BahanBaku>> bahanBakuStream() {
    return _bahan.orderBy('name').snapshots().map((snap) =>
      snap.docs.map((d) => BahanBaku.fromFirestore(d)).toList());
  }

  Future<void> addBahan(BahanBaku b) =>
    _bahan.doc(b.id.toString()).set(b.toFirestore());

  Future<void> updateBahan(BahanBaku b) =>
    _bahan.doc(b.id.toString()).update(b.toFirestore());

  Future<void> deleteBahan(int id) =>
    _bahan.doc(id.toString()).delete();

  // ════════════════════════════════════════════════════════
  // RESEP
  // ════════════════════════════════════════════════════════
  Stream<Map<String, List<Ingredient>>> recipesStream() {
    return _recipes.snapshots().map((snap) {
      final map = <String, List<Ingredient>>{};
      for (final doc in snap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final ings = (data['ingredients'] as List<dynamic>? ?? [])
          .map((i) => Ingredient(
            bahanName: i['bahanName'] ?? '',
            qty: (i['qty'] as num).toDouble(),
            unit: i['unit'] ?? ''))
          .toList();
        map[doc.id] = ings;
      }
      return map;
    });
  }

  Future<void> saveRecipe(String productId, List<Ingredient> ings) =>
    _recipes.doc(productId).set({
      'productId': productId,
      'ingredients': ings.map((i) => {
        'bahanName': i.bahanName,
        'qty': i.qty,
        'unit': i.unit,
      }).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

  // ════════════════════════════════════════════════════════
  // PURCHASE ORDERS
  // ════════════════════════════════════════════════════════
  Stream<List<PurchaseOrder>> purchaseOrdersStream() {
    return _po.orderBy('date', descending: true).snapshots().map((snap) =>
      snap.docs.map((d) => PurchaseOrder.fromFirestore(d)).toList());
  }

  Future<void> addPO(PurchaseOrder po) =>
    _po.doc(po.id).set(po.toFirestore());

  Future<void> receivePO(String id) =>
    _po.doc(id).update({'status': 'diterima'});

  // ════════════════════════════════════════════════════════
  // STOCK OPNAME
  // ════════════════════════════════════════════════════════
  Stream<List<StockOpname>> opnamesStream() {
    return _opnames.orderBy('date', descending: true).snapshots().map((snap) =>
      snap.docs.map((d) => StockOpname.fromFirestore(d)).toList());
  }

  Future<void> addOpname(StockOpname o) =>
    _opnames.doc(o.id).set(o.toFirestore());

  // ════════════════════════════════════════════════════════
  // SETTINGS (single doc)
  // ════════════════════════════════════════════════════════
  Stream<Map<String, dynamic>> settingsStream() {
    return _settings.doc('toko').snapshots().map((snap) =>
      snap.data() as Map<String, dynamic>? ?? {});
  }

  Future<void> updateSettings(Map<String, dynamic> data) =>
    _settings.doc('toko').set(data, SetOptions(merge: true));

  // ════════════════════════════════════════════════════════
  // SEED DATA — jalankan sekali untuk isi Firestore
  // ════════════════════════════════════════════════════════
  Future<void> seedIfEmpty() async {
    final snap = await _products.limit(1).get();
    if (snap.docs.isNotEmpty) return; // sudah ada data

    final batch = _db.batch();

    // Products
    final products = [
      Product(id:1,  name:"Americano",          price:18000, cost:6000,  sold:40, category:"Kopi",   imageUrl:"https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=300&q=80", stock:100),
      Product(id:2,  name:"Butterscotch Latte", price:25000, cost:9000,  sold:40, category:"Kopi",   imageUrl:"https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=300&q=80", stock:80),
      Product(id:3,  name:"Caffe Latte",        price:22000, cost:7500,  sold:40, category:"Kopi",   imageUrl:"https://images.unsplash.com/photo-1561882468-9110e03e0f78?w=300&q=80", stock:90),
      Product(id:4,  name:"Cold Brew",          price:26000, cost:8000,  sold:25, category:"Kopi",   imageUrl:"https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=300&q=80", stock:60),
      Product(id:5,  name:"Cappuccino",         price:24000, cost:8500,  sold:35, category:"Kopi",   imageUrl:"https://images.unsplash.com/photo-1534778101976-62847782c213?w=300&q=80", stock:70),
      Product(id:6,  name:"Matcha Latte",       price:28000, cost:10000, sold:33, category:"Matcha", imageUrl:"https://images.unsplash.com/photo-1515823662972-da6a2e4d3002?w=300&q=80", stock:55),
      Product(id:7,  name:"Es Teh Manis",       price:8000,  cost:2000,  sold:55, category:"Teh",    imageUrl:"https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=300&q=80", stock:150),
      Product(id:8,  name:"Ice Tea Lemon",      price:14000, cost:4000,  sold:21, category:"Teh",    imageUrl:"https://images.unsplash.com/photo-1499638673689-79a0b5115d87?w=300&q=80", stock:120),
      Product(id:9,  name:"Jus Mangga",         price:20000, cost:7000,  sold:18, category:"Jus",    imageUrl:"https://images.unsplash.com/photo-1546173159-315724a31696?w=300&q=80", stock:40),
      Product(id:10, name:"Jus Alpukat",        price:22000, cost:8000,  sold:15, category:"Jus",    imageUrl:"https://images.unsplash.com/photo-1638176066859-4caaa7fbc5e2?w=300&q=80", stock:35, active:false),
      Product(id:11, name:"Jus Jeruk",          price:16000, cost:5000,  sold:28, category:"Jus",    imageUrl:"https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=300&q=80", stock:50),
      Product(id:12, name:"Smoothie Stroberi",  price:24000, cost:8500,  sold:22, category:"Jus",    imageUrl:"https://images.unsplash.com/photo-1570696516188-ade861b84a49?w=300&q=80", stock:45),
    ];
    for (final p in products) {
      batch.set(_products.doc(p.id.toString()), p.toFirestore());
    }

    // Bahan Baku
    final bahans = [
      BahanBaku(id:1,  name:"Biji Kopi Arabica",  unit:"gram",  stock:2400, minStock:500,  price:320,  supplier:"CV Kopi Nusantara"),
      BahanBaku(id:2,  name:"Susu Sapi Segar",    unit:"ml",    stock:8500, minStock:2000, price:12,   supplier:"PT Segar Dairy"),
      BahanBaku(id:3,  name:"Susu Oat",           unit:"ml",    stock:3200, minStock:1000, price:18,   supplier:"PT Segar Dairy"),
      BahanBaku(id:4,  name:"Gula Pasir",         unit:"gram",  stock:4500, minStock:1000, price:15,   supplier:"Toko Bahan Kue"),
      BahanBaku(id:5,  name:"Gula Aren Cair",     unit:"ml",    stock:1200, minStock:500,  price:25,   supplier:"CV Natural Sweet"),
      BahanBaku(id:6,  name:"Matcha Powder",      unit:"gram",  stock:380,  minStock:200,  price:450,  supplier:"Importir Matcha JP"),
      BahanBaku(id:7,  name:"Es Batu",            unit:"pcs",   stock:180,  minStock:300,  price:200,  supplier:"Pabrik Es Lokal"),
      BahanBaku(id:8,  name:"Butterscotch Syrup", unit:"ml",    stock:900,  minStock:300,  price:55,   supplier:"CV Syrup Indonesia"),
      BahanBaku(id:9,  name:"Lemon Segar",        unit:"buah",  stock:45,   minStock:30,   price:3000, supplier:"Pasar Segar"),
      BahanBaku(id:10, name:"Mangga Alphonso",    unit:"gram",  stock:1800, minStock:500,  price:28,   supplier:"Distributor Buah"),
      BahanBaku(id:11, name:"Alpukat",            unit:"gram",  stock:280,  minStock:400,  price:22,   supplier:"Petani Lokal"),
      BahanBaku(id:12, name:"Stroberi",           unit:"gram",  stock:520,  minStock:300,  price:35,   supplier:"Kebun Stroberi"),
    ];
    for (final b in bahans) {
      batch.set(_bahan.doc(b.id.toString()), b.toFirestore());
    }

    // Settings
    batch.set(_settings.doc('toko'), {
      'name': 'Brewy Coffee',
      'alamat': 'Jl. Raya Segar No.1, Bandung',
      'telp': '022-1234567',
      'email': 'admin@brewy.id',
      'taxRate': 11.0,
      'notifLowStock': true,
      'notifDailyReport': true,
      'notifNewOrder': false,
    });

    await batch.commit();
  }

  // Void order — hapus order dan kembalikan stok produk
  Future<void> voidOrder(Order order) async {
    final batch = _db.batch();
    batch.delete(_orders.doc(order.id));
    for (final item in order.items) {
      final ref = _products.doc(item.product.id.toString());
      batch.update(ref, {
        'sold':  FieldValue.increment(-item.qty),
        'stock': FieldValue.increment(item.qty),
      });
    }
    await batch.commit();
  }
}
