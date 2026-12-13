import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/bus_repository.dart';
import '../models/report.dart';

/// Écran statistiques : affluence par tranche horaire + répartition des états.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Map<int, double> _crowd = {};
  Map<BusStatus, int> _statuses = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = BusRepository.instance;
    final crowd = await repo.crowdByTimeSlot();
    final statuses = await repo.statusDistribution();
    if (!mounted) return;
    setState(() {
      _crowd = crowd;
      _statuses = statuses;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ChartCard(
                  title: 'Affluence moyenne par tranche horaire',
                  subtitle: '1 = faible · 3 = élevée',
                  child: SizedBox(height: 220, child: _crowdChart(context)),
                ),
                const SizedBox(height: 16),
                _ChartCard(
                  title: 'Répartition des états signalés',
                  subtitle: '${_statuses.values.fold(0, (a, b) => a + b)} signalements',
                  child: _statusChart(),
                ),
              ],
            ),
    );
  }

  Widget _crowdChart(BuildContext context) {
    final slots = _crowd.keys.toList()..sort();
    final primary = Theme.of(context).colorScheme.primary;

    return BarChart(
      BarChartData(
        maxY: 3,
        minY: 0,
        gridData: const FlGridData(drawVerticalLine: false, horizontalInterval: 1),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
              rod.toY.toStringAsFixed(1),
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 28,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= slots.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${slots[i]}h',
                      style: const TextStyle(fontSize: 11)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < slots.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: _crowd[slots[i]]!,
                  width: 22,
                  color: _crowdColor(_crowd[slots[i]]!, primary),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Color _crowdColor(double v, Color base) {
    if (v >= 2.3) return const Color(0xFFDC2626);
    if (v >= 1.7) return const Color(0xFFEA580C);
    return base;
  }

  Widget _statusChart() {
    final total = _statuses.values.fold(0, (a, b) => a + b);
    if (total == 0) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Pas encore de données.')),
      );
    }
    return Row(
      children: [
        SizedBox(
          width: 170,
          height: 170,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 34,
              sections: [
                for (final e in _statuses.entries)
                  if (e.value > 0)
                    PieChartSectionData(
                      value: e.value.toDouble(),
                      color: e.key.color,
                      radius: 48,
                      title: '${(e.value * 100 / total).round()}%',
                      titleStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in _statuses.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                            color: e.key.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(e.key.label)),
                      Text('${e.value}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _ChartCard(
      {required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            Text(subtitle, style: t.bodySmall),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
