// lib/screens/dashboard/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../widgets/shared_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override State<DashboardScreen> createState() => _State();
}

class _State extends State<DashboardScreen> {
  String _period = 'Minggu Ini';

  @override
  Widget build(BuildContext context) {
    final p     = context.watch<AppProvider>();
    final phone = MediaQuery.of(context).size.width < 720;

    final revenue    = _period == 'Hari Ini' ? p.todayRevenue    : p.revenueForPeriod(_period);
    final profit     = _period == 'Hari Ini' ? p.todayProfit     : p.profitForPeriod(_period);
    final orderCount = _period == 'Hari Ini' ? p.todayOrders     : p.orderCountForPeriod(_period);
    final growth     = p.revenueGrowth(_period);
    final chartData  = p.chartDataForPeriod(_period);
    final recentOrders = p.ordersForPeriod(_period).take(6).toList();
    final isGrowthPos = growth.startsWith('+');

    return Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(color: AppColors.white,
          border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          const Expanded(child: Text('Dashboard',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text))),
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
        ])),

      // Body
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: phone
          ? _phoneBody(p, revenue, profit, orderCount, growth, isGrowthPos, chartData, recentOrders)
          : _tabletBody(p, revenue, profit, orderCount, growth, isGrowthPos, chartData, recentOrders))),
    ]);
  }

  Widget _phoneBody(AppProvider p, double revenue, double profit, int orderCount,
      String growth, bool isGrowthPos, List<ChartData> chartData, List<Order> recentOrders) {
    return Column(children: [
      GridView.count(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.55,
        children: [
          StatCard(label: 'Pendapatan', value: fmtRp(revenue),
            subtitle: growth,
            subtitleColor: isGrowthPos ? AppColors.green : AppColors.red,
            icon: Icons.payments_rounded, color: AppColors.accent, bgColor: AppColors.accentLight),
          StatCard(label: 'Transaksi', value: '$orderCount',
            subtitle: _periodLabel(_period),
            icon: Icons.receipt_long_rounded, color: AppColors.green, bgColor: AppColors.greenLight),
          StatCard(label: 'Profit', value: fmtRp(profit),
            subtitle: revenue > 0 ? '${(profit/revenue*100).round()}% margin' : '-',
            icon: Icons.trending_up_rounded, color: AppColors.orange, bgColor: AppColors.orangeLight),
          StatCard(label: 'Stok Kritis', value: '${p.lowStockBahan.length}',
            subtitle: 'bahan',
            icon: Icons.warning_amber_rounded, color: AppColors.red, bgColor: AppColors.redLight,
            alert: p.lowStockBahan.isNotEmpty),
        ]),
      const SizedBox(height: 12),
      _ChartCard(data: chartData, period: _period),
      const SizedBox(height: 12),
      _LowStock(items: p.lowStockBahan),
      const SizedBox(height: 12),
      _TopProducts(products: p.products),
      const SizedBox(height: 12),
      _RecentOrders(orders: recentOrders),
    ]);
  }

  Widget _tabletBody(AppProvider p, double revenue, double profit, int orderCount,
      String growth, bool isGrowthPos, List<ChartData> chartData, List<Order> recentOrders) {
    return Column(children: [
      Row(children: [
        Expanded(child: StatCard(label: 'Pendapatan', value: fmtRp(revenue),
          subtitle: growth,
          subtitleColor: isGrowthPos ? AppColors.green : AppColors.red,
          icon: Icons.payments_rounded, color: AppColors.accent, bgColor: AppColors.accentLight)),
        const SizedBox(width: 10),
        Expanded(child: StatCard(label: 'Transaksi', value: '$orderCount',
          subtitle: _periodLabel(_period),
          icon: Icons.receipt_long_rounded, color: AppColors.green, bgColor: AppColors.greenLight)),
        const SizedBox(width: 10),
        Expanded(child: StatCard(label: 'Profit', value: fmtRp(profit),
          subtitle: revenue > 0 ? '${(profit/revenue*100).round()}% margin' : '-',
          icon: Icons.trending_up_rounded, color: AppColors.orange, bgColor: AppColors.orangeLight)),
        const SizedBox(width: 10),
        Expanded(child: StatCard(label: 'Stok Kritis', value: '${p.lowStockBahan.length}',
          icon: Icons.warning_amber_rounded, color: AppColors.red, bgColor: AppColors.redLight,
          alert: p.lowStockBahan.isNotEmpty)),
      ]),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _ChartCard(data: chartData, period: _period)),
        const SizedBox(width: 12),
        SizedBox(width: 250, child: _LowStock(items: p.lowStockBahan)),
      ]),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _TopProducts(products: p.products)),
        const SizedBox(width: 12),
        Expanded(child: _RecentOrders(orders: recentOrders)),
      ]),
    ]);
  }

  String _periodLabel(String period) {
    switch (period) {
      case 'Hari Ini':   return 'hari ini';
      case 'Bulan Ini':  return 'bulan ini';
      default:           return 'minggu ini';
    }
  }
}

// ─── Chart Card ───────────────────────────────────────────
class _ChartCard extends StatelessWidget {
  final List<ChartData> data;
  final String period;
  const _ChartCard({required this.data, required this.period});

  @override
  Widget build(BuildContext context) {
    final hasData = data.any((d) => d.value > 0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Trend Pendapatan',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text))),
          if (!hasData)
            const Text('Belum ada data',
              style: TextStyle(fontSize: 11, color: AppColors.textFaint)),
        ]),
        const SizedBox(height: 14),
        SizedBox(height: 140, child: hasData
          ? LineChart(LineChartData(
              gridData: FlGridData(show: true, drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1)),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40,
                  getTitlesWidget: (v, _) {
                    if (v == 0) return const Text('0', style: TextStyle(fontSize: 8, color: AppColors.textFaint));
                    return Text('${(v/1000).toStringAsFixed(0)}rb',
                      style: const TextStyle(fontSize: 8, color: AppColors.textFaint));
                  })),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 18,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= data.length) return const SizedBox();
                    return Text(data[i].label,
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
                spots: data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.value)).toList(),
                isCurved: true, color: AppColors.accent, barWidth: 2.5,
                dotData: FlDotData(show: true, getDotPainter: (_, __, ___, ____) =>
                  FlDotCirclePainter(radius: 4, color: AppColors.white,
                    strokeWidth: 2, strokeColor: AppColors.accent)),
                belowBarData: BarAreaData(show: true, gradient: LinearGradient(
                  colors: [AppColors.accent.withOpacity(0.15), Colors.transparent],
                  begin: Alignment.topCenter, end: Alignment.bottomCenter)),
              )],
            ))
          : const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.bar_chart_rounded, size: 40, color: AppColors.border),
              SizedBox(height: 8),
              Text('Belum ada transaksi', style: TextStyle(fontSize: 12, color: AppColors.textFaint)),
            ]))),
      ]));
  }
}

// ─── Low Stock ────────────────────────────────────────────
class _LowStock extends StatelessWidget {
  final List<BahanBaku> items;
  const _LowStock({required this.items});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Stok Menipis', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        AppBadge(label: '${items.length} item', color: AppColors.red, bgColor: AppColors.redLight),
      ]),
      const SizedBox(height: 12),
      if (items.isEmpty)
        const Row(children: [
          Icon(Icons.check_circle_rounded, color: AppColors.green, size: 16),
          SizedBox(width: 6),
          Text('Semua stok aman', style: TextStyle(fontSize: 12, color: AppColors.green, fontWeight: FontWeight.w600)),
        ])
      else ...items.take(5).map((b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(b.name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text('${b.stock.toInt()}/${b.minStock.toInt()} ${b.unit}',
              style: const TextStyle(fontSize: 12, color: AppColors.red, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (b.stock / b.minStock).clamp(0.0, 1.0),
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.red),
            borderRadius: BorderRadius.circular(3), minHeight: 5),
        ]))),
    ]));
}

// ─── Top Products ─────────────────────────────────────────
class _TopProducts extends StatelessWidget {
  final List<Product> products;
  const _TopProducts({required this.products});
  @override
  Widget build(BuildContext context) {
    final sorted = List<Product>.from(products)..sort((a, b) => b.sold.compareTo(a.sold));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Produk Terlaris', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (sorted.isEmpty)
          const Text('Belum ada data', style: TextStyle(fontSize: 12, color: AppColors.textFaint))
        else ...sorted.take(5).toList().asMap().entries.map((e) {
          final prod = e.value; final i = e.key;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border2))),
            child: Row(children: [
              Container(width: 22, height: 22,
                decoration: BoxDecoration(
                  color: i == 0 ? AppColors.accentLight : AppColors.border2,
                  borderRadius: BorderRadius.circular(6)),
                child: Center(child: Text('#${i+1}', style: TextStyle(fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: i == 0 ? AppColors.accent : AppColors.textSub)))),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(prod.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${prod.sold} terjual',
                  style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
              ])),
              Text(fmtRp(prod.price * prod.sold),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ]));
        }),
      ]));
  }
}

// ─── Recent Orders ────────────────────────────────────────
class _RecentOrders extends StatelessWidget {
  final List<Order> orders;
  const _RecentOrders({required this.orders});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Transaksi Terakhir', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      if (orders.isEmpty)
        const Text('Belum ada transaksi', style: TextStyle(fontSize: 12, color: AppColors.textFaint))
      else ...orders.map((o) {
        final d = o.createdAt;
        final jam = '${d.hour.toString().padLeft(2,"0")}:${d.minute.toString().padLeft(2,"0")}';
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border2))),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.id, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('$jam · ${o.items.length} item · ${o.paymentMethod}',
                style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
            ])),
            AppBadge(label: 'lunas', color: AppColors.green, bgColor: AppColors.greenLight),
            const SizedBox(width: 8),
            Text(fmtRp(o.grandTotal),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ]));
      }),
    ]));
}
