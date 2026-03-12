// lib/screens/inventory/inventory_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../widgets/shared_widgets.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override State<InventoryScreen> createState() => _InventoryScreenState();
}
class _InventoryScreenState extends State<InventoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _tabLabels = const ['Bahan Baku','Resep','Pembelian','Stock Opname','Kartu Stok'];
  @override void initState() { super.initState(); _tabs = TabController(length: 5, vsync: this); }
  @override void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        color: AppColors.white,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Manajemen Inventaris',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.text)),
          const Text('Kelola bahan baku, resep, pembelian, dan stok opname',
            style: TextStyle(fontSize: 13, color: AppColors.textSub)),
          const SizedBox(height: 12),
          TabBar(
            controller: _tabs, isScrollable: true,
            labelColor: AppColors.accent, unselectedLabelColor: AppColors.textSub,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            indicatorColor: AppColors.accent, indicatorWeight: 2,
            tabAlignment: TabAlignment.start,
            tabs: _tabLabels.map((l) => Tab(text: l)).toList()),
        ])),
      Expanded(child: TabBarView(controller: _tabs, children: [
        _BahanBakuTab(), _ResepTab(), _PembelianTab(), _StockOpnameTab(), _KartuStokTab(),
      ])),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────
// BAHAN BAKU TAB
// ─────────────────────────────────────────────────────────────
class _BahanBakuTab extends StatefulWidget {
  @override State<_BahanBakuTab> createState() => _BahanBakuTabState();
}
class _BahanBakuTabState extends State<_BahanBakuTab> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final shown = p.bahanBaku.where((b) =>
      b.name.toLowerCase().contains(_search.toLowerCase())).toList();

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        // Toolbar
        Row(children: [
          Expanded(child: TextField(
            onChanged: (v) => setState(() => _search = v),
            style: const TextStyle(fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'Cari bahan baku...', prefixIcon: Icon(Icons.search, size: 18)),
          )),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: () => _showAddModal(context, p),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('+ Tambah Bahan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 12),
        // Stats – 3 cards stacked in row, icon on top (no overflow)
        Row(children: [
          Expanded(child: _StatCard3('Total Bahan', '${p.bahanBaku.length}', Icons.inventory_2, AppColors.accent, AppColors.accentLight)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard3('Stok Cukup', '${p.bahanBaku.where((b)=>!b.isLow).length}', Icons.check_circle, AppColors.green, AppColors.greenLight)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard3('Stok Menipis', '${p.lowStockBahan.length}', Icons.warning, AppColors.red, AppColors.redLight)),
        ]),
        const SizedBox(height: 12),
        // Table
        Expanded(child: Container(
          decoration: BoxDecoration(color: AppColors.white,
            borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
          child: Column(children: [
            _TableHead(),
            Expanded(child: ListView.separated(
              itemCount: shown.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border2),
              itemBuilder: (_, i) => _BahanRow(bahan: shown[i], onDelete: () => p.deleteBahan(shown[i].id)),
            )),
          ]),
        )),
      ]),
    );
  }

  void _showAddModal(BuildContext context, AppProvider p) {
    final nameCtrl  = TextEditingController();
    final unitCtrl  = TextEditingController(text: 'gram');
    final stockCtrl = TextEditingController();
    final minCtrl   = TextEditingController();
    final priceCtrl = TextEditingController();
    final suppCtrl  = TextEditingController();
    showDialog(context: context, builder: (_) => AppModal(
      title: 'Tambah Bahan Baku',
      child: Column(children: [
        AppInput(label: 'Nama Bahan', hint: 'Biji Kopi Arabica', controller: nameCtrl),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: AppInput(label: 'Satuan', hint: 'gram', controller: unitCtrl)),
          const SizedBox(width: 12),
          Expanded(child: AppInput(label: 'Stok Awal', hint: '1000', controller: stockCtrl, keyboardType: TextInputType.number)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: AppInput(label: 'Min. Stok', hint: '200', controller: minCtrl, keyboardType: TextInputType.number)),
          const SizedBox(width: 12),
          Expanded(child: AppInput(label: 'Harga/Unit (Rp)', hint: '320', controller: priceCtrl, keyboardType: TextInputType.number)),
        ]),
        const SizedBox(height: 12),
        AppInput(label: 'Supplier', hint: 'CV Kopi Nusantara', controller: suppCtrl),
      ]),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () {
            p.addBahan(BahanBaku(
              id: DateTime.now().millisecondsSinceEpoch,
              name: nameCtrl.text, unit: unitCtrl.text,
              stock: double.tryParse(stockCtrl.text) ?? 0,
              minStock: double.tryParse(minCtrl.text) ?? 0,
              price: double.tryParse(priceCtrl.text) ?? 0,
              supplier: suppCtrl.text,
            ));
            Navigator.pop(context);
          },
          child: const Text('💾 Simpan')),
      ],
    ));
  }
}

// ─────────────────────────────────────────────────────────────
// RESEP TAB  –  phone: list → tap → detail (single column)
// ─────────────────────────────────────────────────────────────
class _ResepTab extends StatefulWidget {
  @override State<_ResepTab> createState() => _ResepTabState();
}
class _ResepTabState extends State<_ResepTab> {
  Product? _selected;
  String _search = '';
  List<Ingredient>? _editIngredients;
  bool _showDetail = false; // phone: show detail panel

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    if (_selected == null && p.products.isNotEmpty) _selected = p.products.first;
    final shown = p.products
      .where((x) => x.name.toLowerCase().contains(_search.toLowerCase())).toList();
    final ings = _editIngredients
      ?? (_selected != null ? List<Ingredient>.from(p.getRecipe(_selected!.id)) : <Ingredient>[]);

    return LayoutBuilder(builder: (ctx, constraints) {
      final isWide = constraints.maxWidth >= 600;

      if (isWide) {
        // ── Tablet: side-by-side
        return Row(children: [
          SizedBox(width: 260, child: _ResepList(
            shown: shown, selected: _selected, search: _search,
            p: p,
            onSearch: (v) => setState(() { _search = v; }),
            onSelect: (prod) => setState(() { _selected = prod; _editIngredients = null; }),
          )),
          Expanded(child: _selected == null
            ? const Center(child: Text('Pilih menu', style: TextStyle(color: AppColors.textFaint)))
            : _ResepDetail(selected: _selected!, ings: ings, p: p,
                onChanged: (v) => setState(() => _editIngredients = v),
                onSave: () { p.saveRecipe(_selected!.id, ings); setState(() => _editIngredients = null); },
              )),
        ]);
      }

      // ── Phone: list → push detail
      if (_showDetail && _selected != null) {
        return _ResepDetail(
          selected: _selected!, ings: ings, p: p,
          onBack: () => setState(() => _showDetail = false),
          onChanged: (v) => setState(() => _editIngredients = v),
          onSave: () { p.saveRecipe(_selected!.id, ings); setState(() { _editIngredients = null; _showDetail = false; }); },
        );
      }

      return _ResepList(
        shown: shown, selected: _selected, search: _search, p: p,
        onSearch: (v) => setState(() { _search = v; }),
        onSelect: (prod) => setState(() { _selected = prod; _editIngredients = null; _showDetail = true; }),
      );
    });
  }
}

class _ResepList extends StatelessWidget {
  final List<Product> shown;
  final Product? selected;
  final String search;
  final AppProvider p;
  final ValueChanged<String> onSearch;
  final ValueChanged<Product> onSelect;
  const _ResepList({required this.shown, required this.selected, required this.search,
    required this.p, required this.onSearch, required this.onSelect});

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.white,
    child: Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          onChanged: onSearch,
          style: const TextStyle(fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Cari menu...', prefixIcon: Icon(Icons.search, size: 18)))),
      Expanded(child: ListView.builder(
        itemCount: shown.length,
        itemBuilder: (_, i) {
          final prod = shown[i];
          final isSel = selected?.id == prod.id;
          return GestureDetector(
            onTap: () => onSelect(prod),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isSel ? AppColors.accentLight : null,
                border: Border(
                  left: BorderSide(color: isSel ? AppColors.accent : Colors.transparent, width: 3),
                  bottom: const BorderSide(color: AppColors.border2))),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(8),
                  child: Image.network(prod.imageUrl, width: 40, height: 40, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(width: 40, height: 40,
                      color: AppColors.border2, child: const Icon(Icons.local_cafe, size: 18)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(prod.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                    color: isSel ? AppColors.accent : AppColors.text),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${p.getRecipe(prod.id).length} bahan',
                    style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
                ])),
                const Icon(Icons.chevron_right, size: 18, color: AppColors.textFaint),
              ]),
            ));
        },
      )),
    ]));
}

class _ResepDetail extends StatelessWidget {
  final Product selected;
  final List<Ingredient> ings;
  final AppProvider p;
  final VoidCallback? onBack;
  final ValueChanged<List<Ingredient>> onChanged;
  final VoidCallback onSave;
  const _ResepDetail({required this.selected, required this.ings, required this.p,
    this.onBack, required this.onChanged, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final totalHPP = p.getHPP(selected.id);
    final margin   = selected.price - totalHPP;

    // Build ingredient rows safely (no spread map)
    final ingRows = <Widget>[];
    for (int idx = 0; idx < ings.length; idx++) {
      final ing = ings[idx];
      final bahan = p.bahanBaku.firstWhere(
        (b) => b.name == ing.bahanName,
        orElse: () => BahanBaku(id: 0, name: '', unit: '', stock: 0, minStock: 0, price: 0, supplier: ''));
      ingRows.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border2))),
        child: Row(children: [
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ing.bahanName,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${ing.qty.toStringAsFixed(0)} ${ing.unit}',
                style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
            ])),
          Text(fmtRp(bahan.price * ing.qty),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              final updated = List<Ingredient>.from(ings)..removeAt(idx);
              onChanged(updated);
            },
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints()),
        ])));
    }

    // Build HPP rows safely
    final hppRows = <Widget>[];
    for (final ing in ings) {
      final b = p.bahanBaku.firstWhere(
        (b) => b.name == ing.bahanName,
        orElse: () => BahanBaku(id: 0, name: '', unit: '', stock: 0, minStock: 0, price: 0, supplier: ''));
      hppRows.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(
              '${ing.bahanName} ${ing.qty.toStringAsFixed(0)}${ing.unit}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSub),
              maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            Text(fmtRp(b.price * ing.qty),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
          ])));
    }

    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product header (tablet only – no AppBar)
          if (onBack == null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border)),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(selected.imageUrl,
                    width: 56, height: 56, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 56, height: 56, color: AppColors.border2,
                      child: const Icon(Icons.local_cafe, size: 24)))),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(selected.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
                    Text('${fmtRp(selected.price)} / porsi',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
                  ])),
              ])),
            const SizedBox(height: 14),
          ],

          // Ingredients card
          Container(
            decoration: BoxDecoration(color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Row(children: [
                    const Expanded(child: Text('Komposisi Bahan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text))),
                    TextButton.icon(
                      onPressed: () => _showAddIngredient(context, p),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah', style: TextStyle(fontSize: 13))),
                  ])),
                if (ings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Text('Belum ada bahan. Tap + Tambah.',
                      style: TextStyle(fontSize: 13, color: AppColors.textFaint))),
                ...ingRows,
              ])),
          const SizedBox(height: 14),

          // HPP summary
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kalkulasi HPP',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 10),
                ...hppRows,
                const Divider(color: AppColors.border, height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total HPP',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                    Text(fmtRp(totalHPP),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.accent)),
                  ]),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Margin',
                      style: TextStyle(fontSize: 13, color: AppColors.textSub)),
                    Text(fmtRp(margin),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                        color: margin >= 0 ? AppColors.green : AppColors.red)),
                  ]),
              ])),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('💾 Simpan Resep',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
        ]));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: onBack == null ? null : AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
          onPressed: onBack),
        title: Text(selected.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text))),
      body: body,
    );
  }

  void _showAddIngredient(BuildContext context, AppProvider p) {
    String? selectedBahan = p.bahanBaku.isNotEmpty ? p.bahanBaku.first.name : null;
    final qtyCtrl = TextEditingController();
    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tambah Bahan ke Resep',
          style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: selectedBahan,
            decoration: InputDecoration(labelText: 'Pilih Bahan',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
            items: p.bahanBaku.map((b) => DropdownMenuItem(value: b.name, child: Text(b.name))).toList(),
            onChanged: (v) => setS(() => selectedBahan = v),
          ),
          const SizedBox(height: 12),
          TextField(controller: qtyCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(labelText: 'Jumlah',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              if (selectedBahan == null) return;
              final b = p.bahanBaku.firstWhere((b) => b.name == selectedBahan);
              final updated = List<Ingredient>.from(ings)
                ..add(Ingredient(bahanName: b.name, qty: double.tryParse(qtyCtrl.text) ?? 1, unit: b.unit));
              onChanged(updated);
              Navigator.pop(ctx);
            },
            child: const Text('+ Tambah')),
        ])));
  }
}

// ─────────────────────────────────────────────────────────────
// PEMBELIAN TAB
// ─────────────────────────────────────────────────────────────
class _PembelianTab extends StatefulWidget {
  @override State<_PembelianTab> createState() => _PembelianTabState();
}
class _PembelianTabState extends State<_PembelianTab> {
  String _filter = 'Semua';
  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final shown = _filter == 'Semua' ? p.purchaseOrders
      : p.purchaseOrders.where((o) => o.status == _filter.toLowerCase()).toList();

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Filter + button
        Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: ['Semua','Diterima','Pending'].map((f) => GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _filter == f ? AppColors.accent : AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _filter == f ? AppColors.accent : AppColors.border)),
                child: Text(f, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                  color: _filter == f ? Colors.white : AppColors.textSub))),
            )).toList()))),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: () => _showPOModal(context, p),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Buat PO', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 12),
        // Stats
        Row(children: [
          Expanded(child: _StatCard3('Total PO', '${p.purchaseOrders.length}', Icons.receipt_long, AppColors.accent, AppColors.accentLight)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard3('Nilai Total', fmtRp(p.purchaseOrders.fold(0.0,(s,o)=>s+o.total)), Icons.payments, AppColors.green, AppColors.greenLight)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard3('Pending', '${p.purchaseOrders.where((o)=>o.status=="pending").length}', Icons.hourglass_empty, AppColors.orange, AppColors.orangeLight)),
        ]),
        const SizedBox(height: 12),
        // PO list as cards
        Expanded(child: shown.isEmpty
          ? const Center(child: Text('Belum ada PO', style: TextStyle(fontSize: 14, color: AppColors.textFaint)))
          : ListView.separated(
              itemCount: shown.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final po = shown[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.white,
                    borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(po.id,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.accent))),
                      AppBadge(
                        label: po.status == 'diterima' ? 'Diterima' : 'Pending',
                        color: po.status == 'diterima' ? AppColors.green : AppColors.orange,
                        bgColor: po.status == 'diterima' ? AppColors.greenLight : AppColors.orangeLight),
                    ]),
                    const SizedBox(height: 6),
                    Text(po.supplier, style: const TextStyle(fontSize: 13, color: AppColors.text)),
                    const SizedBox(height: 4),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${po.date.day}/${po.date.month}/${po.date.year}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textFaint)),
                      Text(fmtRp(po.total),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text)),
                    ]),
                    if (po.status == 'pending') ...[
                      const SizedBox(height: 10),
                      SizedBox(width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => p.receivePO(po.id),
                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.green,
                            side: const BorderSide(color: AppColors.green)),
                          child: const Text('✓ Terima PO', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)))),
                    ],
                  ]));
              })),
      ]));
  }

  void _showPOModal(BuildContext context, AppProvider p) {
    final suppCtrl  = TextEditingController();
    final totalCtrl = TextEditingController();
    showDialog(context: context, builder: (_) => AppModal(
      title: 'Buat Purchase Order Baru',
      child: Column(children: [
        AppInput(label: 'Nama Supplier', hint: 'CV Kopi Nusantara', controller: suppCtrl),
        const SizedBox(height: 12),
        AppInput(label: 'Total Nilai (Rp)', hint: '500000', controller: totalCtrl, keyboardType: TextInputType.number),
      ]),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () {
            p.addPO(PurchaseOrder(
              id: 'PO-${(p.purchaseOrders.length + 1).toString().padLeft(3, "0")}',
              date: DateTime.now(), supplier: suppCtrl.text,
              total: double.tryParse(totalCtrl.text) ?? 0,
              status: 'pending', itemCount: 1,
            ));
            Navigator.pop(context);
          },
          child: const Text('📋 Buat PO')),
      ],
    ));
  }
}

// ─────────────────────────────────────────────────────────────
// STOCK OPNAME TAB
// ─────────────────────────────────────────────────────────────
class _StockOpnameTab extends StatefulWidget {
  @override State<_StockOpnameTab> createState() => _StockOpnameTabState();
}
class _StockOpnameTabState extends State<_StockOpnameTab> {
  bool _active = false;
  List<Map<String, dynamic>> _opItems = [];

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();

    if (_active) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Stock Opname Baru',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
            Row(children: [
              OutlinedButton(
                onPressed: () => setState(() => _active = false),
                child: const Text('Batal', style: TextStyle(fontSize: 13))),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final selisih = _opItems.where((x) => (x['diff'] as double) != 0).length;
                  p.addOpname(StockOpname(
                    id: 'SO-${(p.opnames.length + 1).toString().padLeft(3, "0")}',
                    date: DateTime.now(), by: 'Admin',
                    totalItems: _opItems.length, selisih: selisih, status: 'selesai'));
                  setState(() => _active = false);
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
                child: const Text('✓ Selesai', style: TextStyle(fontSize: 13))),
            ]),
          ]),
          const SizedBox(height: 12),
          Expanded(child: Container(
            decoration: BoxDecoration(color: AppColors.white,
              borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: ListView.separated(
              itemCount: _opItems.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border2),
              itemBuilder: (_, i) {
                final item = _opItems[i];
                final diff = (item['actual'] as double) - (item['stock'] as double);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item['name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                      Text('Sistem: ${(item['stock'] as double).toInt()} ${item['unit']}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
                    ])),
                    SizedBox(width: 80,
                      child: TextField(
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: '0', contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                        onChanged: (v) => setState(() {
                          _opItems[i]['actual'] = double.tryParse(v) ?? item['stock'];
                          _opItems[i]['diff']   = _opItems[i]['actual'] - item['stock'];
                        }),
                      )),
                    const SizedBox(width: 10),
                    SizedBox(width: 56, child: Text(
                      diff == 0 ? '—' : (diff > 0 ? '+${diff.toInt()}' : '${diff.toInt()}'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                        color: diff == 0 ? AppColors.textFaint : diff > 0 ? AppColors.green : AppColors.red),
                      textAlign: TextAlign.right)),
                  ]));
              },
            ))),
        ]));
    }

    // List mode
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Riwayat Opname',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
          ElevatedButton.icon(
            onPressed: () {
              _opItems = p.bahanBaku.map((b) => {
                'id': b.id, 'name': b.name, 'unit': b.unit,
                'stock': b.stock, 'actual': b.stock, 'diff': 0.0,
              }).toList();
              setState(() => _active = true);
            },
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Mulai Opname', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 12),
        Expanded(child: p.opnames.isEmpty
          ? const Center(child: Text('Belum ada opname', style: TextStyle(fontSize: 14, color: AppColors.textFaint)))
          : ListView.separated(
              itemCount: p.opnames.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final o = p.opnames[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.white,
                    borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(o.id, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                      const SizedBox(height: 3),
                      Text('${o.date.day}/${o.date.month}/${o.date.year} • oleh ${o.by}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
                      const SizedBox(height: 3),
                      Text('${o.totalItems} item • ${o.selisih} selisih',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                          color: o.selisih > 0 ? AppColors.orange : AppColors.green)),
                    ])),
                    AppBadge(label: o.status, color: AppColors.green, bgColor: AppColors.greenLight),
                  ]));
              })),
      ]));
  }
}

// ─────────────────────────────────────────────────────────────
// KARTU STOK TAB  –  phone: list → detail
// ─────────────────────────────────────────────────────────────
class _KartuStokTab extends StatefulWidget {
  @override State<_KartuStokTab> createState() => _KartuStokTabState();
}
class _KartuStokTabState extends State<_KartuStokTab> {
  BahanBaku? _selected;
  String _search = '';
  bool _showDetail = false;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    if (_selected == null && p.bahanBaku.isNotEmpty) _selected = p.bahanBaku.first;
    final shown = p.bahanBaku
      .where((b) => b.name.toLowerCase().contains(_search.toLowerCase())).toList();
    final mutations = _selected == null ? <Map>[] : [
      {'date': '26/02', 'type': 'keluar', 'ket': 'Pemakaian Produksi', 'qty': -180.0, 'saldo': _selected!.stock},
      {'date': '25/02', 'type': 'masuk',  'ket': 'PO Diterima',        'qty':  500.0, 'saldo': _selected!.stock + 180},
      {'date': '24/02', 'type': 'keluar', 'ket': 'Pemakaian Produksi', 'qty': -200.0, 'saldo': _selected!.stock - 320},
      {'date': '23/02', 'type': 'keluar', 'ket': 'Pemakaian Produksi', 'qty': -180.0, 'saldo': _selected!.stock - 120},
      {'date': '22/02', 'type': 'masuk',  'ket': 'PO Diterima',        'qty':  600.0, 'saldo': _selected!.stock + 60},
    ];

    return LayoutBuilder(builder: (ctx, constraints) {
      final isWide = constraints.maxWidth >= 600;

      Widget detailWidget = _selected == null
        ? const Center(child: Text('Pilih bahan', style: TextStyle(color: AppColors.textFaint)))
        : _KartuDetail(selected: _selected!, mutations: mutations,
            onBack: isWide ? null : () => setState(() => _showDetail = false));

      if (isWide) {
        return Row(children: [
          SizedBox(width: 240, child: _KartuList(shown: shown, selected: _selected,
            p: p, search: _search,
            onSearch: (v) => setState(() => _search = v),
            onSelect: (b) => setState(() { _selected = b; }))),
          Expanded(child: detailWidget),
        ]);
      }

      if (_showDetail && _selected != null) return detailWidget;

      return _KartuList(shown: shown, selected: _selected, p: p, search: _search,
        onSearch: (v) => setState(() => _search = v),
        onSelect: (b) => setState(() { _selected = b; _showDetail = true; }));
    });
  }
}

class _KartuList extends StatelessWidget {
  final List<BahanBaku> shown;
  final BahanBaku? selected;
  final AppProvider p;
  final String search;
  final ValueChanged<String> onSearch;
  final ValueChanged<BahanBaku> onSelect;
  const _KartuList({required this.shown, required this.selected, required this.p,
    required this.search, required this.onSearch, required this.onSelect});

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.white,
    child: Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          onChanged: onSearch, style: const TextStyle(fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Cari bahan...', prefixIcon: Icon(Icons.search, size: 18)))),
      Expanded(child: ListView.builder(
        itemCount: shown.length,
        itemBuilder: (_, i) {
          final b = shown[i];
          final isSel = selected?.id == b.id;
          return GestureDetector(
            onTap: () => onSelect(b),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isSel ? AppColors.accentLight : null,
                border: Border(
                  left: BorderSide(color: isSel ? AppColors.accent : Colors.transparent, width: 3),
                  bottom: const BorderSide(color: AppColors.border2))),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                    color: isSel ? AppColors.accent : AppColors.text),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${b.stock.toInt()} ${b.unit}',
                    style: TextStyle(fontSize: 13, color: b.isLow ? AppColors.red : AppColors.textFaint)),
                ])),
                AppBadge(label: b.isLow ? 'Tipis' : 'Aman',
                  color: b.isLow ? AppColors.red : AppColors.green,
                  bgColor: b.isLow ? AppColors.redLight : AppColors.greenLight),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 18, color: AppColors.textFaint),
              ])));
        })),
    ]));
}

class _KartuDetail extends StatelessWidget {
  final BahanBaku selected;
  final List<Map> mutations;
  final VoidCallback? onBack;
  const _KartuDetail({required this.selected, required this.mutations, this.onBack});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: onBack == null ? null : AppBar(
      backgroundColor: AppColors.white, elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.text), onPressed: onBack),
      title: Text(selected.name,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text))),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (onBack == null) ...[
          Text('Kartu Stok: ${selected.name}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 14),
        ],
        // Info cards 2x2
        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2, childAspectRatio: 2.2,
          mainAxisSpacing: 8, crossAxisSpacing: 8,
          children: [
            _InfoCard('Stok Sekarang', '${selected.stock.toInt()} ${selected.unit}',
              color: selected.isLow ? AppColors.red : AppColors.green,
              bg: selected.isLow ? AppColors.redLight : AppColors.greenLight),
            _InfoCard('Min. Stok', '${selected.minStock.toInt()} ${selected.unit}',
              color: AppColors.orange, bg: AppColors.orangeLight),
            _InfoCard('Harga/Unit', fmtRp(selected.price),
              color: AppColors.accent, bg: AppColors.accentLight),
            _InfoCard('Nilai Stok', fmtRp(selected.stockValue),
              color: AppColors.purple, bg: AppColors.purpleLight),
          ]),
        const SizedBox(height: 14),
        // Mutation list
        Container(
          decoration: BoxDecoration(color: AppColors.white,
            borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: Text('Mutasi Stok',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text))),
            ...mutations.map((m) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border2))),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m['ket'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(children: [
                    Text(m['date'], style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
                    const SizedBox(width: 8),
                    AppBadge(
                      label: m['type'],
                      color: m['type'] == 'masuk' ? AppColors.green : AppColors.orange,
                      bgColor: m['type'] == 'masuk' ? AppColors.greenLight : AppColors.orangeLight),
                  ]),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(
                    '${(m['qty'] as double) > 0 ? "+" : ""}${(m['qty'] as double).toInt()}',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                      color: (m['qty'] as double) > 0 ? AppColors.green : AppColors.red)),
                  Text('Saldo: ${(m['saldo'] as double).toInt()}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
                ]),
              ]),
            )).toList(),
          ])),
      ])));
}

// ─────────────────────────────────────────────────────────────
// SHARED HELPERS
// ─────────────────────────────────────────────────────────────
class _StatCard3 extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color, bg;
  const _StatCard3(this.label, this.value, this.icon, this.color, this.bg);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
    decoration: BoxDecoration(color: AppColors.white,
      borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(children: [
      Container(width: 32, height: 32,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 17)),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSub),
        maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
    ]));
}

class _TableHead extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: const BoxDecoration(color: AppColors.bg,
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      border: Border(bottom: BorderSide(color: AppColors.border))),
    child: Row(children: [
      const Expanded(flex: 3, child: _H('NAMA BAHAN')),
      const Expanded(flex: 2, child: _H('STOK')),
      const Expanded(flex: 2, child: _H('HARGA')),
      const SizedBox(width: 56, child: _H('STATUS')),
      const SizedBox(width: 36),
    ]));
}

class _BahanRow extends StatelessWidget {
  final BahanBaku bahan;
  final VoidCallback onDelete;
  const _BahanRow({required this.bahan, required this.onDelete});
  @override
  Widget build(BuildContext context) => Container(
    color: bahan.isLow ? AppColors.yellowLight.withOpacity(0.4) : null,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(children: [
      Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(bahan.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text),
          maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(bahan.supplier, style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
          maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
      Expanded(flex: 2, child: Text('${bahan.stock.toInt()} ${bahan.unit}',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
          color: bahan.isLow ? AppColors.red : AppColors.text),
        maxLines: 1, overflow: TextOverflow.ellipsis)),
      Expanded(flex: 2, child: Text(fmtRp(bahan.price),
        style: const TextStyle(fontSize: 13, color: AppColors.text),
        maxLines: 1, overflow: TextOverflow.ellipsis)),
      SizedBox(width: 56, child: AppBadge(
        label: bahan.isLow ? 'Tipis' : 'OK',
        color: bahan.isLow ? AppColors.red : AppColors.green,
        bgColor: bahan.isLow ? AppColors.redLight : AppColors.greenLight)),
      IconButton(onPressed: onDelete,
        icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.red),
        padding: EdgeInsets.zero, constraints: const BoxConstraints()),
    ]));
}

class _InfoCard extends StatelessWidget {
  final String label, value;
  final Color color, bg;
  const _InfoCard(this.label, this.value, {required this.color, required this.bg});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppColors.white,
      borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color),
        maxLines: 1, overflow: TextOverflow.ellipsis),
    ]));
}

class _H extends StatelessWidget {
  final String t;
  const _H(this.t);
  @override
  Widget build(BuildContext context) => Text(t,
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
      color: AppColors.textFaint, letterSpacing: 0.5));
}
