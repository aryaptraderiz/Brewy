// lib/screens/report/report_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/models.dart';
import '../../widgets/shared_widgets.dart';
import '../../services/pdf_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String _period   = 'Minggu Ini';
  String _tab      = 'Ringkasan'; // Ringkasan | Transaksi
  String _searchTx = '';

  @override
  Widget build(BuildContext context) {
    final p    = context.watch<AppProvider>();
    final auth = context.watch<AuthProvider>();

    final periodOrders = p.ordersForPeriod(_period);
    final revenue      = p.revenueForPeriod(_period);
    final profit       = p.profitForPeriod(_period);
    final orderCount   = periodOrders.length;
    final soldCount    = p.products.fold(0, (s, x) => s + x.sold);
    final avgTrx       = orderCount > 0 ? revenue / orderCount : 0.0;
    final growth       = p.revenueGrowth(_period);
    final chartData    = p.chartDataForPeriod(_period);

    // Filter search
    final filtered = periodOrders.where((o) =>
      o.id.toLowerCase().contains(_searchTx.toLowerCase()) ||
      o.items.any((i) => i.product.name.toLowerCase().contains(_searchTx.toLowerCase()))
    ).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        decoration: const BoxDecoration(color: AppColors.white,
          border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Laporan',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.text))),
            // Period filter
            ...['Hari Ini','Minggu Ini','Bulan Ini'].map((per) => GestureDetector(
              onTap: () => setState(() => _period = per),
              child: Container(
                margin: const EdgeInsets.only(left: 5),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: _period == per ? AppColors.accent : AppColors.bg,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: _period == per ? AppColors.accent : AppColors.border)),
                child: Text(per, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                  color: _period == per ? Colors.white : AppColors.textSub))))),
          ]),
          const SizedBox(height: 12),
          // Tab bar
          Row(children: [
            ...['Ringkasan','Transaksi'].map((t) => GestureDetector(
            onTap: () => setState(() => _tab = t),
            child: Container(
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(
                  color: _tab == t ? AppColors.accent : Colors.transparent, width: 2))),
              child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                color: _tab == t ? AppColors.accent : AppColors.textSub))))).toList(),
            const Spacer(),
            _ExportButton(
              onExport: () => _exportPdf(context, p,
                revenue, profit, orderCount, periodOrders)),
          ]),
        ])),

      // Body
      Expanded(child: _tab == 'Ringkasan'
        ? _SummaryTab(
            revenue: revenue, profit: profit, orderCount: orderCount,
            soldCount: soldCount, avgTrx: avgTrx, growth: growth,
            chartData: chartData, products: p.products, period: _period)
        : _TransactionTab(
            orders: filtered,
            allOrders: periodOrders,
            search: _searchTx,
            onSearch: (v) => setState(() => _searchTx = v),
            isSuperadmin: auth.user?.isSuperadmin ?? false,
            onVoid: (order) => _confirmVoid(context, p, order))),
    ]);
  }

  Future<void> _exportPdf(BuildContext context, AppProvider p,
      double revenue, double profit, int orderCount, List<Order> orders) async {
    try {
      await PdfService.exportLaporan(
        tokoName:   p.tokoName.isNotEmpty   ? p.tokoName   : 'Brewy Coffee',
        tokoAlamat: p.tokoAlamat.isNotEmpty ? p.tokoAlamat : '',
        tokoTelp:   p.tokoTelp.isNotEmpty   ? p.tokoTelp   : '',
        period:     _period,
        revenue:    revenue,
        profit:     profit,
        orderCount: orderCount,
        orders:     orders,
        products:   p.products,
        context:    context,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal export PDF: $e'),
          backgroundColor: AppColors.red));
      }
    }
  }

  void _confirmVoid(BuildContext context, AppProvider p, Order order) {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Void Transaksi?',
        style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(order.id,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 4),
            Text('${order.items.length} item • ${fmtRp(order.grandTotal)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
          ])),
        const SizedBox(height: 12),
        const Text('Transaksi ini akan dihapus dan stok produk akan dikembalikan.',
          style: TextStyle(fontSize: 13, color: AppColors.textSub)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            try {
              await p.voidOrder(order);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Transaksi berhasil di-void'),
                  backgroundColor: AppColors.green));
            } catch (e) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Gagal void: $e'),
                  backgroundColor: AppColors.red));
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
          child: const Text('Void', style: TextStyle(fontWeight: FontWeight.w700))),
      ]));
  }
}

// ─── Summary Tab ──────────────────────────────────────────
class _SummaryTab extends StatelessWidget {
  final double revenue, profit, avgTrx;
  final int orderCount, soldCount;
  final String growth, period;
  final List<ChartData> chartData;
  final List<Product> products;
  const _SummaryTab({
    required this.revenue, required this.profit, required this.orderCount,
    required this.soldCount, required this.avgTrx, required this.growth,
    required this.chartData, required this.products, required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final isGrowthPos = growth.startsWith('+');
    final sorted = List<Product>.from(products)..sort((a, b) => b.sold.compareTo(a.sold));
    final maxSold = sorted.isEmpty ? 1 : (sorted.first.sold == 0 ? 1 : sorted.first.sold);
    final hasChart = chartData.any((d) => d.value > 0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // KPI cards
        LayoutBuilder(builder: (ctx, c) {
          final isWide = c.maxWidth >= 500;
          final cards = [
            _KpiCard('Total Pendapatan', fmtRp(revenue), growth,
              Icons.payments_rounded, AppColors.accent, AppColors.accentLight,
              subtitleColor: isGrowthPos ? AppColors.green : AppColors.red),
            _KpiCard('Total Transaksi', '$orderCount',
              'Avg ${fmtRp(avgTrx)}/trx',
              Icons.receipt_long_rounded, AppColors.green, AppColors.greenLight),
            _KpiCard('Total Profit', fmtRp(profit),
              revenue > 0 ? 'Margin ${(profit/revenue*100).round()}%' : '-',
              Icons.trending_up_rounded, AppColors.orange, AppColors.orangeLight),
            _KpiCard('Produk Terjual', '$soldCount',
              '${products.length} produk aktif',
              Icons.local_cafe_rounded, AppColors.purple, AppColors.purpleLight),
          ];
          if (isWide) return Row(children: cards.expand((c) => [Expanded(child: c), const SizedBox(width: 10)]).toList()..removeLast());
          return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.45,
            children: cards);
        }),
        const SizedBox(height: 16),

        // Chart
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Grafik Pendapatan',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 14),
            SizedBox(height: 160, child: hasChart
              ? LineChart(LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1)),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42,
                      getTitlesWidget: (v, _) => Text(
                        v >= 1000000 ? '${(v/1000000).toStringAsFixed(0)}jt' : '${(v/1000).toStringAsFixed(0)}rb',
                        style: const TextStyle(fontSize: 9, color: AppColors.textFaint)))),
                    bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= chartData.length) return const SizedBox();
                        return Text(chartData[i].label,
                          style: const TextStyle(fontSize: 9, color: AppColors.textFaint));
                      })),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots.map((s) => LineTooltipItem(
                        fmtRp(s.y),
                        const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))).toList())),
                  lineBarsData: [LineChartBarData(
                    spots: chartData.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.value)).toList(),
                    isCurved: true, color: AppColors.accent, barWidth: 2.5,
                    dotData: FlDotData(show: true,
                      getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                        radius: 4, color: AppColors.white, strokeWidth: 2, strokeColor: AppColors.accent)),
                    belowBarData: BarAreaData(show: true, gradient: LinearGradient(
                      colors: [AppColors.accent.withOpacity(0.18), Colors.transparent],
                      begin: Alignment.topCenter, end: Alignment.bottomCenter)),
                  )]))
              : const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.bar_chart_rounded, size: 40, color: AppColors.border),
                  SizedBox(height: 8),
                  Text('Belum ada transaksi', style: TextStyle(fontSize: 12, color: AppColors.textFaint)),
                ]))),
          ])),
        const SizedBox(height: 14),

        // Product breakdown
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Penjualan per Produk',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 14),
            if (sorted.isEmpty)
              const Text('Belum ada data', style: TextStyle(fontSize: 12, color: AppColors.textFaint))
            else ...sorted.take(6).map((prod) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(6),
                    child: Image.network(prod.imageUrl, width: 28, height: 28, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(width: 28, height: 28,
                        color: AppColors.border2,
                        child: const Icon(Icons.local_cafe, size: 14, color: AppColors.textFaint)))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(prod.name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Text('${prod.sold} terjual',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: prod.sold / maxSold,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                  borderRadius: BorderRadius.circular(4), minHeight: 6),
              ]))),
          ])),
      ]));
  }
}

// ─── Transaction Tab ──────────────────────────────────────
class _TransactionTab extends StatelessWidget {
  final List<Order> orders;
  final List<Order> allOrders;
  final String search;
  final ValueChanged<String> onSearch;
  final bool isSuperadmin;
  final Function(Order) onVoid;
  const _TransactionTab({
    required this.orders, required this.allOrders, required this.search,
    required this.onSearch, required this.isSuperadmin, required this.onVoid,
  });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Search + summary bar
      Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        color: AppColors.white,
        child: Row(children: [
          Expanded(child: TextField(
            onChanged: onSearch,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Cari ID atau nama produk...',
              prefixIcon: const Icon(Icons.search, size: 18),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true, fillColor: AppColors.bg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
          )),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppColors.accentLight, borderRadius: BorderRadius.circular(10)),
            child: Text('${allOrders.length} transaksi',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.accent))),
        ])),

      // List
      Expanded(child: orders.isEmpty
        ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.receipt_long_rounded, size: 48, color: AppColors.border),
            const SizedBox(height: 12),
            Text(search.isNotEmpty ? 'Tidak ditemukan "$search"' : 'Belum ada transaksi',
              style: const TextStyle(fontSize: 14, color: AppColors.textFaint)),
          ]))
        : ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: orders.length,
            itemBuilder: (ctx, i) => _OrderCard(
              order: orders[i],
              isSuperadmin: isSuperadmin,
              onVoid: () => onVoid(orders[i])))),
    ]);
  }
}

// ─── Order Card ───────────────────────────────────────────
class _OrderCard extends StatefulWidget {
  final Order order;
  final bool isSuperadmin;
  final VoidCallback onVoid;
  const _OrderCard({required this.order, required this.isSuperadmin, required this.onVoid});
  @override State<_OrderCard> createState() => _OrderCardState();
}
class _OrderCardState extends State<_OrderCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final d = o.createdAt;
    final tgl = '${d.day.toString().padLeft(2,"0")}/'
                '${d.month.toString().padLeft(2,"0")}/'
                '${d.year}  '
                '${d.hour.toString().padLeft(2,"0")}:'
                '${d.minute.toString().padLeft(2,"0")}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border)),
      child: Column(children: [
        // Main row
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              // Icon
              Container(width: 40, height: 40,
                decoration: BoxDecoration(color: AppColors.accentLight, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.receipt_rounded, color: AppColors.accent, size: 20)),
              const SizedBox(width: 12),
              // Info
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.id,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Row(children: [
                  const Icon(Icons.access_time, size: 12, color: AppColors.textFaint),
                  const SizedBox(width: 4),
                  Text(tgl, style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
                  const SizedBox(width: 8),
                  AppBadge(label: o.paymentMethod, color: AppColors.accent, bgColor: AppColors.accentLight),
                ]),
              ])),
              // Amount + expand
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(fmtRp(o.grandTotal),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text)),
                const SizedBox(height: 2),
                Text('${o.items.length} item',
                  style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
              ]),
              const SizedBox(width: 8),
              Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: AppColors.textFaint, size: 20),
            ])),
        ),

        // Expanded detail
        if (_expanded) ...[
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Items list
              ...o.items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(6),
                    child: Image.network(item.product.imageUrl, width: 32, height: 32, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(width: 32, height: 32,
                        color: AppColors.border2,
                        child: const Icon(Icons.local_cafe, size: 16, color: AppColors.textFaint)))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.product.name,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    Text('${item.qty} × ${fmtRp(item.product.price)}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
                  ])),
                  Text(fmtRp(item.subtotal),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]))),
              const Divider(color: AppColors.border2),
              // Subtotal breakdown
              _TotalRow('Subtotal', fmtRp(o.total)),
              _TotalRow('Pajak', fmtRp(o.tax)),
              _TotalRow('TOTAL', fmtRp(o.grandTotal), isBold: true),
              const SizedBox(height: 10),
              // Void button — only superadmin
              if (widget.isSuperadmin)
                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: widget.onVoid,
                    icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.red),
                    label: const Text('Void Transaksi',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.red),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
            ])),
        ],
      ]));
  }
}

class _TotalRow extends StatelessWidget {
  final String label, value;
  final bool isBold;
  const _TotalRow(this.label, this.value, {this.isBold = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 12,
        fontWeight: isBold ? FontWeight.w800 : FontWeight.w400,
        color: isBold ? AppColors.text : AppColors.textSub)),
      Text(value, style: TextStyle(fontSize: 12,
        fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
        color: isBold ? AppColors.accent : AppColors.text)),
    ]));
}

// ─── KPI Card ─────────────────────────────────────────────
class _KpiCard extends StatelessWidget {
  final String label, value, sub;
  final IconData icon;
  final Color color, bg;
  final Color? subtitleColor;
  const _KpiCard(this.label, this.value, this.sub, this.icon, this.color, this.bg, {this.subtitleColor});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.white,
      borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Row(children: [
        Container(width: 30, height: 30,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 16)),
        const SizedBox(width: 8),
        Expanded(child: Text(label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSub),
          maxLines: 2, overflow: TextOverflow.ellipsis)),
      ]),
      const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text),
        maxLines: 1, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 2),
      Text(sub, style: TextStyle(fontSize: 12,
        color: subtitleColor ?? color, fontWeight: FontWeight.w600),
        maxLines: 1, overflow: TextOverflow.ellipsis),
    ]));
}

// ─── Export Button ────────────────────────────────────────
class _ExportButton extends StatefulWidget {
  final VoidCallback onExport;
  const _ExportButton({required this.onExport});
  @override State<_ExportButton> createState() => _ExportButtonState();
}
class _ExportButtonState extends State<_ExportButton> {
  bool _loading = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _loading ? null : () async {
      setState(() => _loading = true);
      await Future.microtask(widget.onExport);
      if (mounted) setState(() => _loading = false);
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (_loading)
          const SizedBox(width: 14, height: 14,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
        else
          const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 14),
        const SizedBox(width: 6),
        const Text('Export PDF',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
      ])));
}
