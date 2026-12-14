import 'package:flutter/material.dart';

import '../data/bus_repository.dart';
import '../models/bus_line.dart';
import '../models/bus_stop.dart';
import '../models/report.dart';
import '../widgets/line_card.dart';
import '../widgets/report_tile.dart';
import 'add_report_screen.dart';
import 'line_detail_screen.dart';
import 'stats_screen.dart';

/// Écran d'accueil : liste des lignes, recherche et derniers signalements.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // 1. Contrôleur du champ de recherche
  final TextEditingController _searchController = TextEditingController();

  // 2. Les données de l'écran
  List<BusLine> lines = []; // toutes les lignes
  List<BusLine> filteredLines = []; // lignes affichées (après recherche)
  List<BusStop> stops = []; // tous les arrêts
  List<Report> reports = []; // derniers signalements
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();

    // 3. À chaque lettre tapée, on met à jour la liste filtrée
    _searchController.addListener(() {
      _filterLines();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // 4. Charger les données depuis la base SQLite
  Future<void> _loadData() async {
    final repo = BusRepository.instance;
    lines = await repo.getLines();
    stops = await repo.getAllStops();
    reports = await repo.getRecentReports(limit: 10);
    _filterLines();
    if (!mounted) return;
    setState(() {
      isLoading = false;
    });
  }

  // 5. Recherche : on garde une ligne si son code, son nom
  //    ou le nom d'un de ses arrêts contient le texte tapé
  void _filterLines() {
    String searchTerm = _searchController.text.toLowerCase();
    if (searchTerm.isEmpty) {
      filteredLines = List.of(lines);
    } else {
      filteredLines = lines.where((line) =>
          line.code.toLowerCase().contains(searchTerm) ||
          line.name.toLowerCase().contains(searchTerm) ||
          stops.any((stop) =>
              stop.lineId == line.id &&
              stop.name.toLowerCase().contains(searchTerm))).toList();
    }
  }

  // Nombre d'arrêts d'une ligne
  int _stopCount(BusLine line) {
    return stops.where((stop) => stop.lineId == line.id).length;
  }

  // 6. Navigation vers les autres écrans
  Future<void> _openLine(BusLine line) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LineDetailScreen(line: line)),
    );
    _loadData(); // on recharge au retour
  }

  Future<void> _openReportForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddReportScreen()),
    );
    _loadData();
  }

  void _openStats() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StatsScreen()),
    );
  }

  // 7. L'interface
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BusWatch Campus'),
        actions: [
          // Bouton des statistiques
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: _openStats,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openReportForm,
        icon: const Icon(Icons.campaign),
        label: const Text('Signaler un bus'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Champ de recherche
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Rechercher une ligne ou un arrêt...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),

                  // Liste des lignes
                  _title('Lignes (${filteredLines.length})'),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredLines.length,
                    itemBuilder: (context, index) {
                      return LineCard(
                        line: filteredLines[index],
                        stopCount: _stopCount(filteredLines[index]),
                        onTap: () => _openLine(filteredLines[index]),
                      );
                    },
                  ),

                  // Derniers signalements
                  _title('Derniers signalements'),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: reports.length,
                    itemBuilder: (context, index) {
                      return ReportTile(report: reports[index]);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  // Petit titre de section
  Widget _title(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}
