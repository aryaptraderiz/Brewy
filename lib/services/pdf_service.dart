// lib/services/pdf_service.dart
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';

class PdfService {
  static Future<void> exportLaporan({
    required String tokoName,
    required String tokoAlamat,
    required String tokoTelp,
    required String period,
    required double revenue,
    required double profit,
    required int orderCount,
    required List<Order> orders,
    required List<Product> products,
    required BuildContext context,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final tglCetak = '${now.day.toString().padLeft(2,"0")}/'
                     '${now.month.toString().padLeft(2,"0")}/'
                     '${now.year}  '
                     '${now.hour.toString().padLeft(2,"0")}:'
                     '${now.minute.toString().padLeft(2,"0")}';

    final sorted = List<Product>.from(products)..sort((a, b) => b.sold.compareTo(a.sold));
    final margin = revenue > 0 ? (profit / revenue * 100).round() : 0;
    final avgTrx = orderCount > 0 ? revenue / orderCount : 0.0;

    // Colors
    final accentColor  = PdfColor.fromHex('#6C63FF');
    final greenColor   = PdfColor.fromHex('#22C55E');
    final orangeColor  = PdfColor.fromHex('#F97316');
    final textColor    = PdfColor.fromHex('#1A1A2E');
    final subColor     = PdfColor.fromHex('#6B7280');
    final borderColor  = PdfColor.fromHex('#E5E7EB');
    final bgColor      = PdfColor.fromHex('#F9FAFB');
    final headerBg     = PdfColor.fromHex('#6C63FF');

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => [

        // ── Header
        pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            color: headerBg,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12))),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(tokoName,
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white)),
                if (tokoAlamat.isNotEmpty)
                  pw.Text(tokoAlamat,
                    style: pw.TextStyle(fontSize: 10, color: PdfColor.fromHex("#FFFFFFB3"))),
                if (tokoTelp.isNotEmpty)
                  pw.Text('Telp: $tokoTelp',
                    style: pw.TextStyle(fontSize: 10, color: PdfColor.fromHex("#FFFFFFB3"))),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('LAPORAN PENJUALAN',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white)),
                pw.Text('Periode: $period',
                  style: pw.TextStyle(fontSize: 10, color: PdfColor.fromHex("#FFFFFFB3"))),
                pw.Text('Dicetak: $tglCetak',
                  style: pw.TextStyle(fontSize: 10, color: PdfColor.fromHex("#FFFFFFB3"))),
              ]),
            ])),
        pw.SizedBox(height: 20),

        // ── KPI Cards
        pw.Row(children: [
          _kpiCard('Total Pendapatan', _fmtRp(revenue), accentColor, bgColor, borderColor, textColor, subColor),
          pw.SizedBox(width: 10),
          _kpiCard('Total Profit', _fmtRp(profit), greenColor, bgColor, borderColor, textColor, subColor,
            sub: 'Margin $margin%'),
          pw.SizedBox(width: 10),
          _kpiCard('Total Transaksi', '$orderCount', orangeColor, bgColor, borderColor, textColor, subColor,
            sub: 'Avg ${_fmtRp(avgTrx)}/trx'),
        ]),
        pw.SizedBox(height: 20),

        // ── Produk Terlaris
        _sectionTitle('Produk Terlaris', textColor),
        pw.SizedBox(height: 8),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: borderColor),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
          child: pw.Table(
            columnWidths: {
              0: const pw.FixedColumnWidth(30),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FlexColumnWidth(1),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FlexColumnWidth(2),
            },
            children: [
              // Table header
              pw.TableRow(
                decoration: pw.BoxDecoration(color: bgColor),
                children: [
                  _th('#', textColor),
                  _th('Produk', textColor),
                  _th('Terjual', textColor),
                  _th('Harga', textColor),
                  _th('Total', textColor),
                ]),
              // Rows
              ...sorted.take(10).toList().asMap().entries.map((e) {
                final p = e.value; final i = e.key;
                final isEven = i % 2 == 0;
                return pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: isEven ? PdfColors.white : bgColor),
                  children: [
                    _td('${i+1}', subColor, align: pw.TextAlign.center),
                    _td(p.name, textColor),
                    _td('${p.sold}', textColor, align: pw.TextAlign.center),
                    _td(_fmtRp(p.price), textColor, align: pw.TextAlign.right),
                    _td(_fmtRp(p.price * p.sold), accentColor,
                      align: pw.TextAlign.right, bold: true),
                  ]);
              }),
            ])),
        pw.SizedBox(height: 20),

        // ── Riwayat Transaksi
        _sectionTitle('Riwayat Transaksi (${orders.length})', textColor),
        pw.SizedBox(height: 8),
        if (orders.isEmpty)
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
            child: pw.Center(
              child: pw.Text('Belum ada transaksi pada periode ini',
                style: pw.TextStyle(color: subColor, fontSize: 12))))
        else
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
            child: pw.Table(
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FixedColumnWidth(60),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: bgColor),
                  children: [
                    _th('ID Order', textColor),
                    _th('Waktu', textColor),
                    _th('Item', textColor),
                    _th('Metode', textColor),
                    _th('Total', textColor),
                  ]),
                ...orders.take(30).toList().asMap().entries.map((e) {
                  final o = e.value; final i = e.key;
                  final d = o.createdAt;
                  final tgl = '${d.day.toString().padLeft(2,"0")}/'
                               '${d.month.toString().padLeft(2,"0")} '
                               '${d.hour.toString().padLeft(2,"0")}:'
                               '${d.minute.toString().padLeft(2,"0")}';
                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i % 2 == 0 ? PdfColors.white : bgColor),
                    children: [
                      _td(o.id, accentColor),
                      _td(tgl, subColor),
                      _td('${o.items.length}', textColor, align: pw.TextAlign.center),
                      _td(o.paymentMethod, textColor),
                      _td(_fmtRp(o.grandTotal), textColor,
                        align: pw.TextAlign.right, bold: true),
                    ]);
                }),
              ])),

        pw.SizedBox(height: 20),

        // ── Footer
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 12),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: borderColor))),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('$tokoName — Laporan $period',
                style: pw.TextStyle(fontSize: 9, color: subColor)),
              pw.Text('Digenerate oleh Brewy POS',
                style: pw.TextStyle(fontSize: 9, color: subColor)),
            ])),
      ]));

    // Preview & print/share
    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Laporan_${period.replaceAll(" ", "_")}_$tokoName.pdf',
    );
  }

  // ── Helpers ─────────────────────────────────────────────
  static pw.Widget _kpiCard(String label, String value,
      PdfColor color, PdfColor bg, PdfColor border,
      PdfColor textColor, PdfColor subColor, {String? sub}) {
    return pw.Expanded(child: pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: bg, border: pw.Border.all(color: border),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10))),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 10, color: subColor)),
        pw.SizedBox(height: 6),
        pw.Text(value,
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: textColor)),
        if (sub != null) ...[
          pw.SizedBox(height: 3),
          pw.Text(sub, style: pw.TextStyle(fontSize: 10, color: color, fontWeight: pw.FontWeight.bold)),
        ],
      ])));
  }

  static pw.Widget _sectionTitle(String title, PdfColor color) {
    return pw.Text(title,
      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: color));
  }

  static pw.Widget _th(String text, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(text,
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: color)));
  }

  static pw.Widget _td(String text, PdfColor color,
      {pw.TextAlign align = pw.TextAlign.left, bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Text(text,
        textAlign: align,
        style: pw.TextStyle(fontSize: 10, color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)));
  }

  static String _fmtRp(double v) {
    if (v >= 1000000) return 'Rp ${(v/1000000).toStringAsFixed(1)}jt';
    if (v >= 1000)    return 'Rp ${(v/1000).toStringAsFixed(0)}rb';
    return 'Rp ${v.toStringAsFixed(0)}';
  }
}
