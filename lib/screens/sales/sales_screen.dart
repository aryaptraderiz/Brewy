// lib/screens/sales/sales_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../widgets/shared_widgets.dart';
import 'receipt_dialog.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  String _cat  = 'Semua';
  String _q    = '';
  final _ctrl  = TextEditingController();
  final _cats  = const ['Semua','Kopi','Matcha','Teh','Jus'];

  List<Product> _filtered(AppProvider p) => p.activeProducts.where((x) =>
    (_cat == 'Semua' || x.category == _cat) &&
    x.name.toLowerCase().contains(_q.toLowerCase())).toList();

  void _pay(BuildContext ctx, AppProvider p) {
    if (p.cartCount == 0) return;
    showDialog(context: ctx, barrierDismissible: false,
      builder: (_) => ReceiptDialog(
        cart: List.from(p.cart), subtotal: p.cartSubtotal, tax: p.cartTax,
        onConfirm: () async {
          final o = await p.createOrder('QRIS');
          if (!ctx.mounted) return;
          Navigator.pop(ctx);
          showDialog(context: ctx, builder: (_) => ReceiptPrintDialog(order: o));
        }));
  }

  @override
  Widget build(BuildContext context) {
    final p      = context.watch<AppProvider>();
    final phone  = MediaQuery.of(context).size.width < 720;
    final shown  = _filtered(p);
    return phone
      ? _PhoneLayout(cats: _cats, selCat: _cat, q: _q, ctrl: _ctrl, shown: shown, p: p,
          onCat: (c) => setState(() => _cat = c),
          onQ:   (v) => setState(() => _q   = v),
          onPay: () => _pay(context, p))
      : _TabletLayout(cats: _cats, selCat: _cat, q: _q, ctrl: _ctrl, shown: shown, p: p,
          onCat: (c) => setState(() => _cat = c),
          onQ:   (v) => setState(() => _q   = v),
          onPay: () => _pay(context, p));
  }
}

// ═══════════════════════════════════════════════════════════════════
// PHONE
// ═══════════════════════════════════════════════════════════════════
class _PhoneLayout extends StatelessWidget {
  final List<String> cats; final String selCat, q;
  final TextEditingController ctrl; final List<Product> shown;
  final AppProvider p;
  final ValueChanged<String> onCat, onQ;
  final VoidCallback onPay;
  const _PhoneLayout({required this.cats, required this.selCat, required this.q,
    required this.ctrl, required this.shown, required this.p,
    required this.onCat, required this.onQ, required this.onPay});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // ── Search bar
      Container(
        color: AppColors.white,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Row(children: [
          Expanded(child: _SearchBox(ctrl: ctrl, onChanged: onQ)),
          const SizedBox(width: 8),
          _CartBadge(count: p.cartCount, onTap: () => _showCart(context)),
        ]),
      ),
      // ── Category chips
      _CatBar(cats: cats, sel: selCat, onTap: onCat, phone: true),
      // ── Grid
      Expanded(child: shown.isEmpty
        ? const EmptyState(icon: Icons.search_off, title: 'Tidak ditemukan', subtitle: 'Coba kata lain')
        : GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, childAspectRatio: 0.72,
              crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: shown.length,
            itemBuilder: (_, i) => _Card(product: shown[i], p: p))),
      // ── Sticky cart bar (only when cart not empty)
      if (p.cartCount > 0) _StickyBar(p: p, onPay: onPay, onCart: () => _showCart(context)),
    ]);
  }

  void _showCart(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: ctx.read<AppProvider>(),
        child: _CartSheet(onPay: onPay)));
  }
}

// ── Reusable search box
class _SearchBox extends StatelessWidget {
  final TextEditingController ctrl;
  final ValueChanged<String> onChanged;
  const _SearchBox({required this.ctrl, required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
    height: 42,
    decoration: BoxDecoration(
      color: AppColors.bg, borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border)),
    child: Row(children: [
      const SizedBox(width: 10),
      const Icon(Icons.search, size: 18, color: AppColors.textFaint),
      const SizedBox(width: 6),
      Expanded(child: TextField(controller: ctrl, onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: const InputDecoration(hintText: 'Cari produk...',
          border: InputBorder.none, enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 11), filled: false))),
    ]),
  );
}

// ── Cart icon badge
class _CartBadge extends StatelessWidget {
  final int count; final VoidCallback onTap;
  const _CartBadge({required this.count, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Stack(children: [
      Container(width: 42, height: 42,
        decoration: BoxDecoration(
          color: count > 0 ? AppColors.accent : AppColors.border,
          borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 20)),
      if (count > 0) Positioned(top: 0, right: 0,
        child: Container(width: 16, height: 16,
          decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(8)),
          child: Center(child: Text('$count',
            style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w800))))),
    ]),
  );
}

// ── Category tab bar
class _CatBar extends StatelessWidget {
  final List<String> cats; final String sel;
  final ValueChanged<String> onTap; final bool phone;
  const _CatBar({required this.cats, required this.sel, required this.onTap, this.phone = false});
  @override
  Widget build(BuildContext context) => Container(
    height: 42,
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(bottom: BorderSide(color: AppColors.border))),
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      children: cats.map((cat) {
        final on = sel == cat;
        return GestureDetector(
          onTap: () => onTap(cat),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: on ? AppColors.accent : AppColors.bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? AppColors.accent : AppColors.border)),
            child: Center(child: Text(cat, style: TextStyle(fontSize: 12,
              fontWeight: FontWeight.w600,
              color: on ? Colors.white : AppColors.textSub)))));
      }).toList()));
}

// ── Product card (phone) — fills its grid cell cleanly
class _Card extends StatelessWidget {
  final Product product; final AppProvider p;
  const _Card({required this.product, required this.p});

  @override
  Widget build(BuildContext context) {
    final qty = p.getCartQty(product.id);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
          blurRadius: 6, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Photo (fixed height)
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          child: AspectRatio(
            aspectRatio: 1.3,
            child: CachedNetworkImage(
              imageUrl: product.imageUrl, fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.border2),
              errorWidget: (_, __, ___) => Container(color: AppColors.border2,
                child: const Icon(Icons.local_cafe, color: AppColors.textFaint, size: 32))))),
        // ── Info
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(fmtRp(product.price),
                  style: const TextStyle(fontSize: 13, color: AppColors.accent, fontWeight: FontWeight.w800)),
              ]),
              // ── Add / qty control
              qty > 0
                ? _QtyRow(qty: qty,
                    onMinus: () => p.removeFromCart(product.id),
                    onPlus:  () => p.addToCart(product))
                : SizedBox(
                    width: double.infinity, height: 34,
                    child: ElevatedButton(
                      onPressed: () => p.addToCart(product),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      child: const Text('+ Tambah'))),
            ]),
        )),
      ]));
  }
}

class _QtyRow extends StatelessWidget {
  final int qty; final VoidCallback onMinus, onPlus;
  const _QtyRow({required this.qty, required this.onMinus, required this.onPlus});
  @override
  Widget build(BuildContext context) => Row(children: [
    _Btn(label: '−', color: AppColors.accentLight, fg: AppColors.accent, onTap: onMinus),
    Expanded(child: Center(child: Text('$qty',
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)))),
    _Btn(label: '+', color: AppColors.accent, fg: Colors.white, onTap: onPlus),
  ]);
}

class _Btn extends StatelessWidget {
  final String label; final Color color, fg; final VoidCallback onTap;
  const _Btn({required this.label, required this.color, required this.fg, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(width: 34, height: 34,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
      child: Center(child: Text(label,
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: fg)))));
}

// ── Sticky bottom bar
class _StickyBar extends StatelessWidget {
  final AppProvider p; final VoidCallback onPay, onCart;
  const _StickyBar({required this.p, required this.onPay, required this.onCart});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
    decoration: BoxDecoration(
      color: AppColors.white,
      border: const Border(top: BorderSide(color: AppColors.border)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 14, offset: const Offset(0, -4))]),
    child: Row(children: [
      Expanded(child: GestureDetector(
        onTap: onCart,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${p.cartCount} item  •  ${fmtRp(p.cartTotal)}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
          Text('Ketuk untuk lihat keranjang',
            style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
        ]))),
      const SizedBox(width: 12),
      ElevatedButton.icon(
        onPressed: onPay,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        icon: const Icon(Icons.qr_code, size: 18),
        label: const Text('Bayar')),
    ]));
}

// ── Cart bottom sheet
class _CartSheet extends StatelessWidget {
  final VoidCallback onPay;
  const _CartSheet({required this.onPay});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.80),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // handle
        Center(child: Container(margin: const EdgeInsets.only(top: 12, bottom: 4),
          width: 36, height: 4,
          decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
        // header
        Padding(padding: const EdgeInsets.fromLTRB(18, 8, 8, 0),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Keranjang  •  ${p.cartCount} item',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            TextButton(onPressed: () { p.clearCart(); Navigator.pop(context); },
              child: const Text('Kosongkan', style: TextStyle(color: AppColors.red, fontSize: 12))),
          ])),
        const Divider(height: 12),
        // items
        Flexible(child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: p.cart.length,
          itemBuilder: (_, i) {
            final item = p.cart[i];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(imageUrl: item.product.imageUrl,
                    width: 54, height: 54, fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(
                      width: 54, height: 54, color: AppColors.border2,
                      child: const Icon(Icons.local_cafe, size: 24, color: AppColors.textFaint)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.product.name,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  Text(fmtRp(item.product.price),
                    style: const TextStyle(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w600)),
                ])),
                _QtyRow(qty: item.qty,
                  onMinus: () => p.removeFromCart(item.product.id),
                  onPlus:  () => p.addToCart(item.product)),
              ]));
          })),
        // summary + pay
        Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
          child: Column(children: [
            _Row2('Subtotal', fmtRp(p.cartSubtotal)),
            const SizedBox(height: 4),
            _Row2('Pajak 11%', fmtRp(p.cartTax)),
            const Divider(height: 16),
            _Row2('Total', fmtRp(p.cartTotal), big: true),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () { Navigator.pop(context); onPay(); },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                icon: const Icon(Icons.qr_code, size: 20),
                label: const Text('Bayar dengan QRIS'))),
          ])),
      ]));
  }
}

class _Row2 extends StatelessWidget {
  final String l, v; final bool big;
  const _Row2(this.l, this.v, {this.big = false});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(l, style: TextStyle(fontSize: big ? 16 : 13,
        fontWeight: big ? FontWeight.w800 : FontWeight.w400,
        color: big ? AppColors.text : AppColors.textSub)),
      Text(v, style: TextStyle(fontSize: big ? 20 : 13,
        fontWeight: FontWeight.w800,
        color: big ? AppColors.accent : AppColors.text)),
    ]);
}

// ═══════════════════════════════════════════════════════════════════
// TABLET (side-by-side layout, unchanged logic)
// ═══════════════════════════════════════════════════════════════════
class _TabletLayout extends StatelessWidget {
  final List<String> cats; final String selCat, q;
  final TextEditingController ctrl; final List<Product> shown;
  final AppProvider p;
  final ValueChanged<String> onCat, onQ;
  final VoidCallback onPay;
  const _TabletLayout({required this.cats, required this.selCat, required this.q,
    required this.ctrl, required this.shown, required this.p,
    required this.onCat, required this.onQ, required this.onPay});

  @override
  Widget build(BuildContext context) => Row(children: [
    // product area
    Expanded(child: Column(children: [
      Container(height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: const BoxDecoration(color: AppColors.white,
          border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          Expanded(child: _SearchBox(ctrl: ctrl, onChanged: onQ)),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: p.cartCount > 0 ? onPay : null,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
            icon: const Icon(Icons.qr_code, size: 16),
            label: const Text('Bayar', style: TextStyle(fontWeight: FontWeight.w700))),
        ])),
      _CatBar(cats: cats, sel: selCat, onTap: onCat),
      Expanded(child: shown.isEmpty
        ? const EmptyState(icon: Icons.search_off, title: 'Tidak ditemukan', subtitle: '')
        : LayoutBuilder(builder: (ctx, c) => GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: (c.maxWidth / 155).floor().clamp(2, 5),
              childAspectRatio: 0.72, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: shown.length,
            itemBuilder: (_, i) => _Card(product: shown[i], p: p)))),
    ])),
    // cart sidebar
    _TabletCart(p: p, onPay: onPay),
  ]);
}

class _TabletCart extends StatelessWidget {
  final AppProvider p; final VoidCallback onPay;
  const _TabletCart({required this.p, required this.onPay});
  @override
  Widget build(BuildContext context) => Container(
    width: 260,
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(left: BorderSide(color: AppColors.border))),
    child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          const Expanded(child: Text('🛒 Keranjang',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          Text('${p.cartCount} item',
            style: const TextStyle(fontSize: 13, color: AppColors.textFaint)),
        ])),
      Expanded(child: p.cart.isEmpty
        ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.shopping_cart_outlined, size: 38, color: AppColors.textFaint),
            SizedBox(height: 8),
            Text('Keranjang kosong', style: TextStyle(fontSize: 12, color: AppColors.textFaint))]))
        : ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: p.cart.length,
            itemBuilder: (_, i) {
              final it = p.cart[i];
              return Padding(padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(imageUrl: it.product.imageUrl,
                      width: 38, height: 38, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 38, height: 38, color: AppColors.border2))),
                  const SizedBox(width: 8),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(it.product.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(fmtRp(it.product.price),
                      style: const TextStyle(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w700)),
                  ])),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    _SmBtn('−', AppColors.accentLight, AppColors.accent,
                      () => p.removeFromCart(it.product.id)),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: Text('${it.qty}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
                    _SmBtn('+', AppColors.accent, Colors.white,
                      () => p.addToCart(it.product)),
                  ]),
                ]));
            })),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
        child: Column(children: [
          _Row2('Subtotal', fmtRp(p.cartSubtotal)),
          const SizedBox(height: 4),
          _Row2('Pajak 11%', fmtRp(p.cartTax)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: AppColors.accentLight, borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              Text(fmtRp(p.cartTotal),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.accent)),
            ])),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () {},
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.text,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              child: const Text('Tunai', style: TextStyle(fontSize: 12)))),
            const SizedBox(width: 7),
            Expanded(child: ElevatedButton(
              onPressed: p.cartCount > 0 ? onPay : null,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              child: const Text('QRIS', style: TextStyle(fontSize: 12)))),
          ]),
        ])),
    ]));
}

class _SmBtn extends StatelessWidget {
  final String l; final Color bg, fg; final VoidCallback onTap;
  const _SmBtn(this.l, this.bg, this.fg, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(width: 22, height: 22,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Center(child: Text(l,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)))));
}
