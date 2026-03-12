// lib/screens/sales/receipt_dialog.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/shared_widgets.dart';

// ─── Payment Dialog (QRIS) ────────────────────────────────
class ReceiptDialog extends StatefulWidget {
  final List<CartItem> cart;
  final double subtotal;
  final double tax;
  final VoidCallback onConfirm;
  const ReceiptDialog({
    super.key,
    required this.cart,
    required this.subtotal,
    required this.tax,
    required this.onConfirm,
  });
  @override
  State<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<ReceiptDialog> {
  int _remaining = 60;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() {
        _remaining--;
        if (_remaining <= 0) _expired = true;
      });
      return _remaining > 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.subtotal + widget.tax;
    final hot   = _remaining < 20;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Container(
        width: 400,
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
              child: Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pembayaran QRIS',
                      style: TextStyle(fontSize: 12, color: Colors.white70)),
                    Text(fmtRp(total),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
                  ])),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    backgroundColor: Colors.white.withOpacity(0.15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
                  child: const Text('← Kembali', style: TextStyle(fontSize: 12))),
              ])),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  // QR Code
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 12, offset: const Offset(0, 4))]),
                    child: Column(children: [
                      if (_expired)
                        Container(
                          width: 180, height: 180,
                          decoration: BoxDecoration(
                            color: AppColors.redLight,
                            borderRadius: BorderRadius.circular(12)),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.qr_code_2, size: 64, color: AppColors.red),
                              SizedBox(height: 8),
                              Text('QR Kedaluwarsa',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.red)),
                            ]))
                      else
                        QrImageView(
                          data: 'BREWY-${DateTime.now().millisecondsSinceEpoch}-${total.toInt()}',
                          version: QrVersions.auto,
                          size: 180,
                          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.text),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square, color: AppColors.text)),
                      const SizedBox(height: 12),
                      const Text('Scan dengan aplikasi e-wallet',
                        style: TextStyle(fontSize: 12, color: AppColors.textSub, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6, runSpacing: 4, alignment: WrapAlignment.center,
                        children: ['GoPay','OVO','DANA','ShopeePay','LinkAja','BCA','Mandiri']
                          .map((w) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border)),
                            child: Text(w,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSub))))
                          .toList()),
                    ])),
                  const SizedBox(height: 14),
                  // Timer
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (_expired || hot) ? AppColors.redLight : AppColors.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_expired || hot) ? AppColors.red.withOpacity(0.3) : AppColors.border)),
                    child: Column(children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(
                          _expired ? 'QR sudah kedaluwarsa' : 'Berlaku selama',
                          style: TextStyle(
                            fontSize: 12,
                            color: (_expired || hot) ? AppColors.red : AppColors.textSub)),
                        Text(
                          '${(_remaining ~/ 60).toString().padLeft(2,"0")}:${(_remaining % 60).toString().padLeft(2,"0")}',
                          style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800,
                            color: (_expired || hot) ? AppColors.red : AppColors.text)),
                      ]),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (_remaining / 60).clamp(0.0, 1.0),
                        backgroundColor: AppColors.border,
                        valueColor: AlwaysStoppedAnimation(
                          (_expired || hot) ? AppColors.red : AppColors.accent),
                        borderRadius: BorderRadius.circular(3),
                        minHeight: 6),
                    ])),
                  const SizedBox(height: 14),
                  // Button
                  if (_expired)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _remaining = 60;
                          _expired = false;
                          _startTimer();
                        }),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Generate QR Baru',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.accent,
                          side: const BorderSide(color: AppColors.accent),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))))
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: widget.onConfirm,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Konfirmasi Pembayaran',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
                ]))),
          ])));
  }
}

// ─── Receipt Print Dialog ─────────────────────────────────
class ReceiptPrintDialog extends StatelessWidget {
  final Order order;
  const ReceiptPrintDialog({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final app  = context.read<AppProvider>();
    final auth = context.read<AuthProvider>();

    final tokoName   = app.tokoName.isNotEmpty   ? app.tokoName   : 'Brewy Coffee';
    final tokoAlamat = app.tokoAlamat.isNotEmpty  ? app.tokoAlamat : '';
    final tokoTelp   = app.tokoTelp.isNotEmpty   ? app.tokoTelp   : '';
    final kasirName  = auth.user?.name ?? 'Kasir';

    final d   = order.createdAt;
    final tgl = '${d.day.toString().padLeft(2,"0")}/'
                '${d.month.toString().padLeft(2,"0")}/'
                '${d.year}  '
                '${d.hour.toString().padLeft(2,"0")}:'
                '${d.minute.toString().padLeft(2,"0")}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Container(
        width: 380,
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Success header
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
              child: Column(children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.check_circle, color: Colors.white, size: 32)),
                const SizedBox(height: 10),
                const Text('Pembayaran Berhasil!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                Text('QRIS • $tgl',
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
              ])),
            // Body
            Flexible(
              child: SingleChildScrollView(
                child: _ReceiptBody(
                  order: order,
                  tokoName: tokoName,
                  tokoAlamat: tokoAlamat,
                  tokoTelp: tokoTelp,
                  kasirName: kasirName))),
            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(children: [
                Expanded(child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.print_outlined, size: 16),
                  label: const Text('Cetak', style: TextStyle(fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
                const SizedBox(width: 10),
                Expanded(child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Selesai',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
              ])),
          ])));
  }
}

// ─── Receipt Body ─────────────────────────────────────────
class _ReceiptBody extends StatelessWidget {
  final Order order;
  final String tokoName, tokoAlamat, tokoTelp, kasirName;
  const _ReceiptBody({
    required this.order,
    required this.tokoName,
    required this.tokoAlamat,
    required this.tokoTelp,
    required this.kasirName,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Store info
          Center(child: Column(children: [
            Text(tokoName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
            if (tokoAlamat.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(tokoAlamat,
                style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
                textAlign: TextAlign.center),
            ],
            if (tokoTelp.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Telp: $tokoTelp',
                style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
            ],
          ])),
          const SizedBox(height: 12),
          const _Dashed(),
          const SizedBox(height: 10),
          // Invoice info
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('No. Invoice',
                style: TextStyle(fontSize: 11, color: AppColors.textFaint)),
              Text(order.id,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.text)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Kasir',
                style: TextStyle(fontSize: 11, color: AppColors.textFaint)),
              Text(kasirName,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.text)),
            ]),
          ]),
          const SizedBox(height: 10),
          const Divider(color: AppColors.border),
          const SizedBox(height: 6),
          // Items
          ...order.items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.product.name,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                Text('${item.qty} × ${fmtRp(item.product.price)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
              ])),
              Text(fmtRp(item.subtotal),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
            ]))),
          const SizedBox(height: 4),
          const _Dashed(),
          const SizedBox(height: 10),
          _ReceiptRow('Subtotal', fmtRp(order.total)),
          _ReceiptRow('Pajak', fmtRp(order.tax)),
          _ReceiptRow('Biaya layanan', 'Gratis'),
          const SizedBox(height: 8),
          // Total
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.accentLight, borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('TOTAL',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
              Text(fmtRp(order.grandTotal),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.accent)),
            ])),
          const SizedBox(height: 12),
          // Payment
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.greenLight, borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.qr_code, color: AppColors.green, size: 20),
              const SizedBox(width: 8),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('QRIS — Pembayaran Digital',
                  style: TextStyle(fontSize: 13, color: AppColors.green, fontWeight: FontWeight.w700)),
                Text('Transaksi berhasil dikonfirmasi',
                  style: TextStyle(fontSize: 12, color: AppColors.green)),
              ]),
            ])),
          const SizedBox(height: 14),
          const _Dashed(),
          const SizedBox(height: 10),
          // Barcode + footer
          Center(child: Column(children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(36, (i) => Container(
                width: i % 3 == 0 ? 3 : i % 5 == 0 ? 2 : 1,
                height: 32,
                color: AppColors.text,
                margin: const EdgeInsets.symmetric(horizontal: 0.3)))),
            const SizedBox(height: 6),
            Text(order.id,
              style: const TextStyle(fontSize: 11, color: AppColors.textFaint, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            const Text('Terima kasih atas kunjungan Anda! 🙏',
              style: TextStyle(fontSize: 12, color: AppColors.textFaint)),
          ])),
        ]));
  }
}

// ─── Helpers ──────────────────────────────────────────────
class _Dashed extends StatelessWidget {
  const _Dashed();
  @override
  Widget build(BuildContext context) => Row(
    children: List.generate(40, (_) => Expanded(
      child: Container(
        height: 1, margin: const EdgeInsets.symmetric(horizontal: 1),
        color: AppColors.border))));
}

class _ReceiptRow extends StatelessWidget {
  final String label, value;
  const _ReceiptRow(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
      Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text)),
    ]));
}
