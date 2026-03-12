// lib/models/models.dart
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

// ─── Product ──────────────────────────────────────────────
class Product {
  final int id;
  String name;
  double price;
  double cost;
  int sold;
  String category;
  String imageUrl;
  int stock;
  bool active;

  Product({
    required this.id, required this.name, required this.price,
    required this.cost, required this.sold, required this.category,
    required this.imageUrl, required this.stock, this.active = true,
  });

  double get margin => price > 0 ? ((price - cost) / price) * 100 : 0;
  double get profit => price - cost;

  Product copyWith({
    String? name, double? price, double? cost, int? sold,
    String? category, String? imageUrl, int? stock, bool? active,
  }) => Product(
    id: id, name: name ?? this.name, price: price ?? this.price,
    cost: cost ?? this.cost, sold: sold ?? this.sold,
    category: category ?? this.category, imageUrl: imageUrl ?? this.imageUrl,
    stock: stock ?? this.stock, active: active ?? this.active,
  );

  // ── Firestore ──
  Map<String, dynamic> toFirestore() => {
    'id': id, 'name': name, 'price': price, 'cost': cost,
    'sold': sold, 'category': category, 'imageUrl': imageUrl,
    'stock': stock, 'active': active,
  };

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return Product(
      id: (m['id'] as num).toInt(),
      name: m['name'] ?? '',
      price: (m['price'] as num).toDouble(),
      cost: (m['cost'] as num).toDouble(),
      sold: (m['sold'] as num).toInt(),
      category: m['category'] ?? '',
      imageUrl: m['imageUrl'] ?? '',
      stock: (m['stock'] as num).toInt(),
      active: m['active'] ?? true,
    );
  }

  // legacy local map (masih dipakai beberapa tempat)
  Map<String, dynamic> toMap() => toFirestore()..['active'] = active ? 1 : 0;
  factory Product.fromMap(Map<String, dynamic> m) => Product(
    id: m['id'], name: m['name'], price: m['price'], cost: m['cost'],
    sold: m['sold'], category: m['category'], imageUrl: m['imageUrl'],
    stock: m['stock'], active: m['active'] == 1 || m['active'] == true,
  );
}

// ─── Cart Item ────────────────────────────────────────────
class CartItem {
  final Product product;
  int qty;
  CartItem({required this.product, this.qty = 1});
  double get subtotal => product.price * qty;
  CartItem copyWith({int? qty}) => CartItem(product: product, qty: qty ?? this.qty);

  Map<String, dynamic> toFirestore() => {
    'productId': product.id,
    'productName': product.name,
    'price': product.price,
    'qty': qty,
    'subtotal': subtotal,
  };
}

// ─── Order ────────────────────────────────────────────────
class Order {
  final String id;
  final DateTime createdAt;
  final List<CartItem> items;
  final double total;
  final double tax;
  final String paymentMethod;
  final String customerName;
  final String tableNo;

  Order({
    required this.id, required this.createdAt, required this.items,
    required this.total, required this.tax, required this.paymentMethod,
    this.customerName = '', this.tableNo = '',
  });

  double get grandTotal => total + tax;

  Map<String, dynamic> toFirestore() => {
    'id': id,
    'createdAt': Timestamp.fromDate(createdAt),
    'items': items.map((i) => i.toFirestore()).toList(),
    'total': total,
    'tax': tax,
    'grandTotal': grandTotal,
    'paymentMethod': paymentMethod,
    'customerName': customerName,
    'tableNo': tableNo,
  };

  factory Order.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    final rawItems = (m['items'] as List<dynamic>? ?? []);
    final items = rawItems.map((i) {
      final prod = Product(
        id: (i['productId'] as num).toInt(),
        name: i['productName'] ?? '',
        price: (i['price'] as num).toDouble(),
        cost: 0, sold: 0, category: '', imageUrl: '', stock: 0,
      );
      return CartItem(product: prod, qty: (i['qty'] as num).toInt());
    }).toList();

    return Order(
      id: m['id'] ?? doc.id,
      createdAt: (m['createdAt'] as Timestamp).toDate(),
      items: items,
      total: (m['total'] as num).toDouble(),
      tax: (m['tax'] as num).toDouble(),
      paymentMethod: m['paymentMethod'] ?? '',
      customerName: m['customerName'] ?? '',
      tableNo: m['tableNo'] ?? '',
    );
  }
}

// ─── Bahan Baku ───────────────────────────────────────────
class BahanBaku {
  int id;
  String name, unit, supplier;
  double stock, minStock, price;

  BahanBaku({
    required this.id, required this.name, required this.unit,
    required this.stock, required this.minStock, required this.price,
    required this.supplier,
  });

  bool get isLow => stock < minStock;
  double get stockValue => stock * price;

  BahanBaku copyWith({
    String? name, String? unit, double? stock, double? minStock,
    double? price, String? supplier,
  }) => BahanBaku(
    id: id, name: name ?? this.name, unit: unit ?? this.unit,
    stock: stock ?? this.stock, minStock: minStock ?? this.minStock,
    price: price ?? this.price, supplier: supplier ?? this.supplier,
  );

  Map<String, dynamic> toFirestore() => {
    'id': id, 'name': name, 'unit': unit, 'stock': stock,
    'minStock': minStock, 'price': price, 'supplier': supplier,
  };

  factory BahanBaku.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return BahanBaku(
      id: (m['id'] as num).toInt(),
      name: m['name'] ?? '',
      unit: m['unit'] ?? '',
      stock: (m['stock'] as num).toDouble(),
      minStock: (m['minStock'] as num).toDouble(),
      price: (m['price'] as num).toDouble(),
      supplier: m['supplier'] ?? '',
    );
  }
}

// ─── Ingredient ───────────────────────────────────────────
class Ingredient {
  String bahanName, unit;
  double qty;
  Ingredient({required this.bahanName, required this.qty, required this.unit});
}

// ─── Purchase Order ───────────────────────────────────────
class PurchaseOrder {
  final String id, supplier;
  final DateTime date;
  final double total;
  String status;
  final int itemCount;

  PurchaseOrder({
    required this.id, required this.date, required this.supplier,
    required this.total, required this.status, required this.itemCount,
  });

  Map<String, dynamic> toFirestore() => {
    'id': id, 'supplier': supplier,
    'date': Timestamp.fromDate(date),
    'total': total, 'status': status, 'itemCount': itemCount,
  };

  factory PurchaseOrder.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return PurchaseOrder(
      id: m['id'] ?? doc.id,
      supplier: m['supplier'] ?? '',
      date: (m['date'] as Timestamp).toDate(),
      total: (m['total'] as num).toDouble(),
      status: m['status'] ?? 'pending',
      itemCount: (m['itemCount'] as num).toInt(),
    );
  }
}

// ─── Stock Opname ─────────────────────────────────────────
class StockOpname {
  final String id, by, status;
  final DateTime date;
  final int totalItems, selisih;

  StockOpname({
    required this.id, required this.date, required this.by,
    required this.totalItems, required this.selisih, required this.status,
  });

  Map<String, dynamic> toFirestore() => {
    'id': id, 'by': by, 'status': status,
    'date': Timestamp.fromDate(date),
    'totalItems': totalItems, 'selisih': selisih,
  };

  factory StockOpname.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return StockOpname(
      id: m['id'] ?? doc.id,
      by: m['by'] ?? '',
      status: m['status'] ?? '',
      date: (m['date'] as Timestamp).toDate(),
      totalItems: (m['totalItems'] as num).toInt(),
      selisih: (m['selisih'] as num).toInt(),
    );
  }
}

// ─── Kasir ────────────────────────────────────────────────
class Kasir {
  int id;
  String name, role, email;
  bool active;
  Kasir({required this.id, required this.name, required this.role,
    required this.email, this.active = true});
}

// ─── Chart Data ───────────────────────────────────────────
class ChartData {
  final String label;
  final double value;
  ChartData(this.label, this.value);
}
