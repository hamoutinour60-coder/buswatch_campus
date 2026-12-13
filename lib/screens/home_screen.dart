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
  // 1. Les données affichées par l'écran
  List<BusLine> lignes = [];
  List<BusStop> arrets = [];
  List<Report> signalements = [];
  String recherche = '';
  bool chargement = true;

  @override
  void initState() {
    super.initState();
    chargerDonnees();
  }

  // 2. Charger les données depuis la base SQLite
  Future<void> chargerDonnees() async {
    final repo = BusRepository.instance;
    final l = await repo.getLines();
    final a = await repo.getAllStops();
    final s = await repo.getRecentReports(limit: 10);
    if (!mounted) return;
    setState(() {
      lignes = l;
      arrets = a;
      signalements = s;
      chargement = false;
    });
  }

  // 3. Recherche : on garde une ligne si son code, son nom
  //    ou un de ses arrêts contient le texte tapé
  List<BusLine> lignesFiltrees() {
    final texte = recherche.toLowerCase();
    if (texte.isEmpty) return lignes;

    return lignes.where((ligne) {
      final dansLeNom = ligne.code.toLowerCase().contains(texte) ||
          ligne.name.toLowerCase().contains(texte);
      final dansUnArret = arrets.any((arret) =>
          arret.lineId == ligne.id &&
          arret.name.toLowerCase().contains(texte));
      return dansLeNom || dansUnArret;
    }).toList();
  }

  // Nombre d'arrêts d'une ligne
  int nombreArrets(BusLine ligne) {
    return arrets.where((arret) => arret.lineId == ligne.id).length;
  }

  // 4. Navigation vers les autres écrans
  Future<void> ouvrirLigne(BusLine ligne) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LineDetailScreen(line: ligne)),
    );
    chargerDonnees(); // on recharge au retour
  }

  Future<void> ouvrirSignalement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddReportScreen()),
    );
    chargerDonnees();
  }

  void ouvrirStatistiques() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StatsScreen()),
    );
  }

  // 5. L'interface
  @override
  Widget build(BuildContext context) {
    final liste = lignesFiltrees();

    return Scaffold(
      appBar: AppBar(
        title: const Text('BusWatch Campus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: ouvrirStatistiques,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: ouvrirSignalement,
        icon: const Icon(Icons.campaign),
        label: const Text('Signaler un bus'),
      ),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                // Barre de recherche
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Rechercher une ligne ou un arrêt...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (texte) => setState(() => recherche = texte),
                  ),
                ),

                // Liste des lignes
                titre('Lignes (${liste.length})'),
                for (final ligne in liste)
                  LineCard(
                    line: ligne,
                    stopCount: nombreArrets(ligne),
                    onTap: () => ouvrirLigne(ligne),
                  ),

                // Derniers signalements
                titre('Derniers signalements'),
                for (final s in signalements) ReportTile(report: s),
              ],
            ),
    );
  }

  // Petit titre de section
  Widget titre(String texte) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        texte,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}
