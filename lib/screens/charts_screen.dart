import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/invoice.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  List<Invoice> _invoices = [];
  Map<String, dynamic>? _gst;
  Map<String, dynamic>? _overview;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final inv = await DatabaseService.instance.getInvoices();
    final gst = await DatabaseService.instance.getGstSummary();
    final ov = await DatabaseService.instance.getOverview();
    if (mounted) {
      setState(() {
        _invoices = inv;
        _gst = gst;
        _overview = ov;
        _loading = false;
      });
    }
  }

  /// Last 7 days revenue (paid + partial amount paid)
  List<MapEntry<String, double>> _dailyRevenue() {
    final map = <String, double>{};
    final now = DateTime.now();
    for (var i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      map[key] = 0;
    }
    for (final inv in _invoices) {
      final c = inv.createdAt ?? '';
      if (c.length < 10) continue;
      final key = c.substring(0, 10);
      if (!map.containsKey(key)) continue;
      map[key] = map[key]! + inv.amountPaid.clamp(0, inv.total);
    }
    return map.entries.toList();
  }

  @override
  Widget build(BuildContext context) {
    final daily = _dailyRevenue();
    final maxY = daily.fold<double>(0, (m, e) => e.value > m ? e.value : m);
    final byRate = (_gst?['byRate'] as List?) ?? [];
    final paid = _invoices.where((i) => i.status == 'paid').length;
    final unpaid = _invoices.where((i) => i.status != 'paid').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Revenue (last 7 days)',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 220,
                  child: daily.every((e) => e.value == 0)
                      ? const Center(
                          child: Text('No sales in the last 7 days',
                              style: TextStyle(color: Colors.black45)))
                      : BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (maxY * 1.2).clamp(1, double.infinity),
                            barTouchData: BarTouchData(enabled: true),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 42,
                                  getTitlesWidget: (v, _) => Text(
                                    v >= 1000
                                        ? '${(v / 1000).toStringAsFixed(1)}k'
                                        : v.toInt().toString(),
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, _) {
                                    final i = v.toInt();
                                    if (i < 0 || i >= daily.length) {
                                      return const SizedBox.shrink();
                                    }
                                    final d = daily[i].key.substring(5); // MM-DD
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(d,
                                          style: const TextStyle(fontSize: 10)),
                                    );
                                  },
                                ),
                              ),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            gridData: const FlGridData(show: true, drawVerticalLine: false),
                            barGroups: [
                              for (var i = 0; i < daily.length; i++)
                                BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: daily[i].value,
                                      width: 16,
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(4)),
                                      color: const Color(
                                          AppConstants.brandColorValue),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 24),
                const Text('Invoice status',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: (paid + unpaid) == 0
                      ? const Center(
                          child: Text('No invoices yet',
                              style: TextStyle(color: Colors.black45)))
                      : PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                            sections: [
                              if (paid > 0)
                                PieChartSectionData(
                                  value: paid.toDouble(),
                                  title: 'Paid\n$paid',
                                  color: Colors.green.shade600,
                                  radius: 50,
                                  titleStyle: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600),
                                ),
                              if (unpaid > 0)
                                PieChartSectionData(
                                  value: unpaid.toDouble(),
                                  title: 'Open\n$unpaid',
                                  color: Colors.orange.shade700,
                                  radius: 50,
                                  titleStyle: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600),
                                ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 24),
                const Text('Tax by GST rate',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (byRate.isEmpty)
                  const Text('No tax data yet',
                      style: TextStyle(color: Colors.black45))
                else
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: (() {
                          double m = 0;
                          for (final r in byRate) {
                            final v = ((r as Map)['tax'] as num).toDouble();
                            if (v > m) m = v;
                          }
                          return (m * 1.2).clamp(1.0, double.infinity);
                        })(),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (v, _) => Text(
                                v.toInt().toString(),
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final i = v.toInt();
                                if (i < 0 || i >= byRate.length) {
                                  return const SizedBox.shrink();
                                }
                                final rate = (byRate[i] as Map)['rate'];
                                return Text('$rate%',
                                    style: const TextStyle(fontSize: 10));
                              },
                            ),
                          ),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(drawVerticalLine: false),
                        barGroups: [
                          for (var i = 0; i < byRate.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: ((byRate[i] as Map)['tax'] as num)
                                      .toDouble(),
                                  width: 22,
                                  color: Colors.teal.shade600,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4)),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Snapshot',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        _kv('Products', '${_overview?['products'] ?? 0}'),
                        _kv('Clients', '${_overview?['clients'] ?? 0}'),
                        _kv('Invoices', '${_overview?['invoices'] ?? 0}'),
                        _kv('Revenue (paid)',
                            '${AppConstants.currency}${(_overview?['revenuePaid'] as num?)?.toStringAsFixed(2) ?? '0'}'),
                        _kv('To collect',
                            '${AppConstants.currency}${(_overview?['moneyToReceive'] as num?)?.toStringAsFixed(2) ?? '0'}'),
                        _kv('Low stock', '${_overview?['lowStock'] ?? 0}'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: Colors.black54)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
