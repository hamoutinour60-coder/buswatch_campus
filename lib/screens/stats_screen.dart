import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/bus_repository.dart';
import '../models/report.dart';

/// Écran des statistiques : 2 graphiques faits avec fl_chart.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  // 1. Les données
  Map<int, double> affluence = {}; // tranche horaire -> affluence moyenne
  Map<BusStatus, int> etats = {}; // état -> nombre de signalements
  bool chargement = true;

  @override
  void initState() {
    super.initState();
    chargerStats();
  }

  // 2. Charger les statistiques depuis la base
  Future<void> chargerStats() async {
    final repo = BusRepository.instance;
    final a = await repo.crowdByTimeSlot();
    final e = await repo.statusDistribution();
    if (!mounted) return;
    setState(() {
      affluence = a;
      etats = e;
      chargement = false;
    });
  }

  // 3. L'interface
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                titre('Affluence moyenne par tranche horaire'),
                SizedBox(height: 220, child: graphiqueAffluence()),
                const SizedBox(height: 32),
                titre('Répartition des états'),
                SizedBox(height: 220, child: graphiqueEtats()),
                // Légende du camembert
                for (final e in etats.entries)
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(radius: 8, backgroundColor: e.key.color),
                    title: Text(e.key.label),
                    trailing: Text('${e.value}'),
                  ),
              ],
            ),
    );
  }

  // Graphique en barres : une barre par tranche de 2 heures
  Widget graphiqueAffluence() {
    final tranches = affluence.keys.toList()..sort();

    return BarChart(
      BarChartData(
        maxY: 3, // l'affluence va de 1 à 3
        barGroups: [
          for (var i = 0; i < tranches.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: affluence[tranches[i]]!,
                  color: Colors.indigo,
                  width: 20,
                ),
              ],
            ),
        ],
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          // Sous chaque barre : l'heure de début de la tranche (7h, 9h...)
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (valeur, meta) =>
                  Text('${tranches[valeur.toInt()]}h'),
            ),
          ),
        ),
      ),
    );
  }

  // Graphique en camembert : une part par état du bus
  Widget graphiqueEtats() {
    return PieChart(
      PieChartData(
        sections: [
          for (final e in etats.entries)
            if (e.value > 0)
              PieChartSectionData(
                value: e.value.toDouble(),
                color: e.key.color,
                title: '${e.value}',
                titleStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
        ],
      ),
    );
  }

  Widget titre(String texte) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        texte,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}
