// lib/screens/products/products_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../widgets/shared_widgets.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _search = '';
  String _catFilter = 'Semua';
  final _cats = const ['Semua','Kopi','Matcha','Teh','Jus'];

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final shown = p.products.where((x) =>
      (_catFilter == 'Semua' || x.category == _catFilter) &&
      x.name.toLowerCase().contains(_search.toLowerCase())
    ).toList();

    return Column(children: [
      // ── Header
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: const BoxDecoration(color: AppColors.white,
          border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Manajemen Produk',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
            Text('${p.products.length} produk terdaftar',
              style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
          ])),
          ElevatedButton.icon(
            onPressed: () => _showProductModal(context, p, null),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('+ Tambah', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
          ),
        ]),
      ),

      // ── Body
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Stats row
          Row(children: [
            Expanded(child: _StatCard('Total', '${p.products.length}',      Icons.local_cafe_rounded,    AppColors.accent, AppColors.accentLight)),
            const SizedBox(width: 8),
            Expanded(child: _StatCard('Aktif', '${p.products.where((x)=>x.active).length}', Icons.check_circle_rounded, AppColors.green, AppColors.greenLight)),
            const SizedBox(width: 8),
            Expanded(child: _StatCard('Nonaktif', '${p.products.where((x)=>!x.active).length}', Icons.cancel_rounded, AppColors.red, AppColors.redLight)),
            const SizedBox(width: 8),
            Expanded(child: _StatCard('Terjual', '${p.products.fold(0,(s,x)=>s+x.sold)}', Icons.shopping_bag_rounded, AppColors.orange, AppColors.orangeLight)),
          ]),
          const SizedBox(height: 14),

          // Filter chips + search
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              ..._cats.map((c) => GestureDetector(
                onTap: () => setState(() => _catFilter = c),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: _catFilter == c ? AppColors.accent : AppColors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _catFilter == c ? AppColors.accent : AppColors.border)),
                  child: Text(c, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: _catFilter == c ? Colors.white : AppColors.textSub))))),
              const SizedBox(width: 10),
              SizedBox(width: 180, child: TextField(
                onChanged: (v) => setState(() => _search = v),
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Cari produk...', prefixIcon: Icon(Icons.search, size: 18)),
              )),
            ]),
          ),
          const SizedBox(height: 14),

          // Product list – card style, works on any screen width
          if (shown.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text('Tidak ada produk', style: TextStyle(fontSize: 14, color: AppColors.textFaint))))
          else ...shown.map((prod) => _ProductCard(
            product: prod,
            onEdit:   () => _showProductModal(context, p, prod),
            onDelete: () => _confirmDelete(context, p, prod),
            onToggle: () => p.toggleProduct(prod.id))),
        ]),
      )),
    ]);
  }

  void _confirmDelete(BuildContext context, AppProvider p, Product product) {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Hapus Produk?', style: TextStyle(fontWeight: FontWeight.w800)),
      content: Text('Produk "${product.name}" akan dihapus permanen.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () { p.deleteProduct(product.id); Navigator.pop(context); },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
          child: const Text('Hapus')),
      ]));
  }

  void _showProductModal(BuildContext context, AppProvider p, Product? existing) {
    final nameCtrl  = TextEditingController(text: existing?.name  ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toStringAsFixed(0) : '');
    final costCtrl  = TextEditingController(text: existing != null ? existing.cost.toStringAsFixed(0)  : '');
    final stockCtrl = TextEditingController(text: existing?.stock.toString() ?? '');
    final imgCtrl   = TextEditingController(text: existing?.imageUrl ?? '');
    String selectedCat = existing?.category ?? 'Kopi';

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(existing != null ? 'Edit Produk' : 'Tambah Produk',
          style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          _Field('Nama Produk', nameCtrl),
          const SizedBox(height: 12),
          _Field('Harga Jual (Rp)', priceCtrl, isNumber: true),
          const SizedBox(height: 12),
          _Field('HPP / Modal (Rp)', costCtrl, isNumber: true),
          const SizedBox(height: 12),
          _Field('Stok Awal', stockCtrl, isNumber: true),
          const SizedBox(height: 12),
          _Field('URL Gambar', imgCtrl),
          const SizedBox(height: 14),
          Align(alignment: Alignment.centerLeft,
            child: const Text('Kategori', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: ['Kopi','Matcha','Teh','Jus'].map((cat) =>
            GestureDetector(
              onTap: () => setS(() => selectedCat = cat),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: selectedCat == cat ? AppColors.accent : AppColors.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: selectedCat == cat ? AppColors.accent : AppColors.border)),
                child: Text(cat, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                  color: selectedCat == cat ? Colors.white : AppColors.textSub))))).toList()),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              try {
                if (existing != null) {
                  await p.updateProduct(existing.copyWith(
                    name: nameCtrl.text,
                    price: double.tryParse(priceCtrl.text) ?? existing.price,
                    cost:  double.tryParse(costCtrl.text)  ?? existing.cost,
                    stock: int.tryParse(stockCtrl.text)    ?? existing.stock,
                    category: selectedCat,
                    imageUrl: imgCtrl.text.isNotEmpty ? imgCtrl.text : existing.imageUrl,
                  ));
                } else {
                  await p.addProduct(Product(
                    id: DateTime.now().millisecondsSinceEpoch,
                    name:     nameCtrl.text,
                    price:    double.tryParse(priceCtrl.text) ?? 0,
                    cost:     double.tryParse(costCtrl.text)  ?? 0,
                    sold:     0,
                    category: selectedCat,
                    imageUrl: imgCtrl.text,
                    stock:    int.tryParse(stockCtrl.text)    ?? 0,
                  ));
                }
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                print('❌ Save product error: $e');
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                    content: Text('Gagal simpan: $e'),
                    backgroundColor: AppColors.red));
                }
              }
            },
            child: Text(existing != null ? '💾 Simpan' : '+ Tambah')),
        ])));
  }
}

// ─── Product Card (list style – no overflow) ──────────────
class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit, onDelete, onToggle;
  const _ProductCard({required this.product, required this.onEdit, required this.onDelete, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final margin = product.price > 0
      ? ((product.price - product.cost) / product.price * 100).round() : 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: product.active ? AppColors.white : AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        // Image
        ClipRRect(borderRadius: BorderRadius.circular(10),
          child: Image.network(product.imageUrl, width: 56, height: 56, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 56, height: 56, color: AppColors.border2,
              child: const Icon(Icons.local_cafe, size: 24, color: AppColors.textFaint)))),
        const SizedBox(width: 12),
        // Info
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(product.name,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                color: product.active ? AppColors.text : AppColors.textFaint),
              maxLines: 1, overflow: TextOverflow.ellipsis)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: product.active ? AppColors.greenLight : AppColors.redLight,
                borderRadius: BorderRadius.circular(20)),
              child: Text(product.active ? 'Aktif' : 'Nonaktif',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                  color: product.active ? AppColors.green : AppColors.red))),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            AppBadge(label: product.category, color: AppColors.accent, bgColor: AppColors.accentLight),
            const SizedBox(width: 8),
            Text('Margin $margin%', style: TextStyle(fontSize: 12,
              color: margin >= 30 ? AppColors.green : AppColors.orange,
              fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            Text(fmtRp(product.price),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.accent)),
            const SizedBox(width: 10),
            Text('Stok: ${product.stock}',
              style: TextStyle(fontSize: 12,
                color: product.stock < 20 ? AppColors.red : AppColors.textSub)),
            const SizedBox(width: 10),
            Text('${product.sold} terjual',
              style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
          ]),
        ])),
        // Actions
        Column(children: [
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.accent),
            padding: const EdgeInsets.all(6), constraints: const BoxConstraints()),
          IconButton(
            onPressed: onToggle,
            icon: Icon(product.active ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 18, color: AppColors.textSub),
            padding: const EdgeInsets.all(6), constraints: const BoxConstraints()),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
            padding: const EdgeInsets.all(6), constraints: const BoxConstraints()),
        ]),
      ]),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color, bg;
  const _StatCard(this.label, this.value, this.icon, this.color, this.bg);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(color: AppColors.white,
      borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSub),
        maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
    ]),
  );
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final bool isNumber;
  const _Field(this.label, this.ctrl, {this.isNumber = false});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    keyboardType: isNumber ? TextInputType.number : TextInputType.text,
    style: const TextStyle(fontSize: 14),
    decoration: InputDecoration(labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
  );
}

class _H extends StatelessWidget {
  final String t;
  const _H(this.t);
  @override
  Widget build(BuildContext context) => Text(t,
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
      color: AppColors.textFaint, letterSpacing: 0.5));
}
