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

/// Écran d'accueil : catalogue des lignes, recherche, derniers signalements.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = BusRepository.instance;
  final _searchCtrl = TextEditingController();

  List<BusLine> _lines = [];
  Map<int, List<BusStop>> _stopsByLine = {};
  List<Report> _recent = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final lines = await _repo.getLines();
    final stops = await _repo.getAllStops();
    final recent = await _repo.getRecentReports(limit: 10);
    final byLine = <int, List<BusStop>>{};
    for (final s in stops) {
      byLine.putIfAbsent(s.lineId, () => []).add(s);
    }
    if (!mounted) return;
    setState(() {
      _lines = lines;
      _stopsByLine = byLine;
      _recent = recent;
      _loading = false;
    });
  }

  /// Minuscules + suppression des accents : "Cité" == "cite".
  static String _normalize(String s) {
    const from = 'àâäáãéèêëíìîïóòôöõúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final lower = s.toLowerCase();
    final buf = StringBuffer();
    for (final ch in lower.split('')) {
      final i = from.indexOf(ch);
      buf.write(i == -1 ? ch : to[i]);
    }
    return buf.toString();
  }

  /// Lignes filtrées + arrêt correspondant (si la recherche porte sur un arrêt).
  List<(BusLine, String?)> get _filtered {
    final q = _normalize(_query.trim());
    if (q.isEmpty) return [for (final l in _lines) (l, null)];
    final result = <(BusLine, String?)>[];
    for (final line in _lines) {
      if (_normalize(line.code).contains(q) ||
          _normalize(line.name).contains(q)) {
        result.add((line, null));
        continue;
      }
      final stops = _stopsByLine[line.id] ?? const <BusStop>[];
      final match = stops.where((s) => _normalize(s.name).contains(q));
      if (match.isNotEmpty) result.add((line, match.first.name));
    }
    return result;
  }

  Future<void> _openLine(BusLine line) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LineDetailScreen(line: line)),
    );
    _load();
  }

  Future<void> _openAddReport() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddReportScreen()),
    );
    if (added == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.directions_bus_filled),
            SizedBox(width: 8),
            Text('BusWatch Campus'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Statistiques',
            icon: const Icon(Icons.bar_chart),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StatsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddReport,
        icon: const Icon(Icons.campaign),
        label: const Text('Signaler un bus'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Rechercher une ligne ou un arrêt…',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              ),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  _SectionTitle('Lignes (${filtered.length})', textTheme),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Aucune ligne ne correspond.')),
                    ),
                  for (final (line, matched) in filtered)
                    LineCard(
                      line: line,
                      stopCount: _stopsByLine[line.id]?.length ?? 0,
                      matchedStop: matched,
                      onTap: () => _openLine(line),
                    ),
                  const SizedBox(height: 8),
                  _SectionTitle('Derniers signalements', textTheme),
                  if (_recent.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Aucun signalement pour le moment.')),
                    ),
                  for (final r in _recent) ReportTile(report: r),
                ],
              ),
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final TextTheme textTheme;
  const _SectionTitle(this.text, this.textTheme);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(text,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      );
}
