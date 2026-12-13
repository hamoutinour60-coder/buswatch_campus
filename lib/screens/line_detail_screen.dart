import 'package:flutter/material.dart';

import '../data/bus_repository.dart';
import '../models/bus_line.dart';
import '../models/bus_stop.dart';
import '../models/report.dart';
import '../services/eta_calculator.dart';
import '../services/session.dart';
import '../widgets/report_tile.dart';
import '../widgets/status_badge.dart';
import 'add_report_screen.dart';

/// Détail d'une ligne : arrêts ordonnés, position du dernier bus et ETA.
class LineDetailScreen extends StatefulWidget {
  final BusLine line;
  const LineDetailScreen({super.key, required this.line});

  @override
  State<LineDetailScreen> createState() => _LineDetailScreenState();
}

class _LineDetailScreenState extends State<LineDetailScreen> {
  final _repo = BusRepository.instance;

  List<BusStop> _stops = [];
  Report? _latest;
  List<StopEta> _etas = [];
  List<Report> _history = [];
  Map<int, int> _myVotes = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lineId = widget.line.id!;
    final stops = await _repo.getStops(lineId);
    final latest = await _repo.getLatestReportForLine(lineId);
    final history = await _repo.getRecentReports(lineId: lineId, limit: 15);
    final votes = await _repo.getUserVotes(Session.currentUserId);
    if (!mounted) return;
    setState(() {
      _stops = stops;
      _latest = latest;
      _etas = EtaCalculator.compute(stops, latest);
      _history = history;
      _myVotes = votes;
      _loading = false;
    });
  }

  Future<void> _vote(Report r, int value) async {
    await _repo.vote(r.id!, Session.currentUserId, value);
    await _load();
    if (!mounted) return;
    final stillVisible = _history.any((h) => h.id == r.id);
    if (!stillVisible) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Signalement masqué : $kHideThreshold votes « faux » atteints.'),
      ));
    }
  }

  Future<void> _addReport() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddReportScreen(initialLineId: widget.line.id),
      ),
    );
    if (added == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    // Index des éléments de la liste :
    // [0] en-tête | [1..n] arrêts | [n+1] titre historique | [n+2..] historique
    final n = _etas.length;
    final itemCount = 1 + n + 1 + (_history.isEmpty ? 1 : _history.length);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: line.color,
        title: Text('Ligne ${line.code}'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: line.color,
        foregroundColor: Colors.white,
        onPressed: _addReport,
        icon: const Icon(Icons.campaign),
        label: const Text('Signaler'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: itemCount,
                itemBuilder: (context, i) {
                  if (i == 0) return _header(context);
                  if (i <= n) {
                    return _StopRow(
                      eta: _etas[i - 1],
                      isFirst: i == 1,
                      isLast: i == n,
                      lineColor: line.color,
                    );
                  }
                  if (i == n + 1) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                      child: Text('Historique des signalements',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    );
                  }
                  if (_history.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Aucun signalement.')),
                    );
                  }
                  final r = _history[i - n - 2];
                  return ReportTile(
                    report: r,
                    showLine: false,
                    myVote: _myVotes[r.id] ?? 0,
                    onVote: (v) => _vote(r, v),
                  );
                },
              ),
            ),
    );
  }

  Widget _header(BuildContext context) {
    final line = widget.line;
    final latest = _latest;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: line.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line.color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(line.name,
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text('${_stops.length} arrêts', style: textTheme.bodySmall),
          const Divider(height: 20),
          if (latest == null) ...[
            const Row(
              children: [
                Icon(Icons.info_outline, size: 18),
                SizedBox(width: 6),
                Expanded(
                  child: Text('Aucun signalement récent (moins d\'1 h) : '
                      'heures d\'arrivée indisponibles.'),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Icon(Icons.location_on, color: line.color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    const TextSpan(text: 'Bus vu à '),
                    TextSpan(
                        text: latest.stopName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    TextSpan(
                        text:
                            ' à ${EtaCalculator.formatTime(latest.createdAt)}'),
                  ])),
                ),
                Text(timeAgo(latest.createdAt), style: textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                StatusBadge(status: latest.status),
                const SizedBox(width: 12),
                CrowdIndicator(level: latest.crowdLevel),
                const SizedBox(width: 6),
                Text(crowdLabel(latest.crowdLevel), style: textTheme.bodySmall),
              ],
            ),
            if (latest.status == BusStatus.panne) ...[
              const SizedBox(height: 8),
              const Text(
                '⚠ Bus signalé en panne : ETA suspendue.',
                style: TextStyle(color: Color(0xFFDC2626)),
              ),
            ],
            if (latest.status == BusStatus.retard) ...[
              const SizedBox(height: 8),
              const Text(
                'Bus signalé en retard : les heures sont calculées '
                'depuis le dernier signalement.',
                style: TextStyle(color: Color(0xFFCA8A04)),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Un arrêt dans la frise verticale.
class _StopRow extends StatelessWidget {
  final StopEta eta;
  final bool isFirst;
  final bool isLast;
  final Color lineColor;

  const _StopRow({
    required this.eta,
    required this.isFirst,
    required this.isLast,
    required this.lineColor,
  });

  @override
  Widget build(BuildContext context) {
    const reportedColor = Color(0xFFEA580C);
    final grey = Colors.grey.shade400;

    final Color dotColor;
    final String subtitle;
    final Widget trailing;

    switch (eta.state) {
      case StopState.passed:
        dotColor = grey;
        subtitle = 'Déjà passé';
        trailing = const Text('—', style: TextStyle(color: Colors.grey));
      case StopState.current:
        dotColor = reportedColor;
        subtitle = 'Bus signalé ici';
        trailing = Text(eta.etaLabel,
            style: const TextStyle(
                color: reportedColor, fontWeight: FontWeight.bold));
      case StopState.upcoming:
        dotColor = lineColor;
        subtitle = eta.eta == null
            ? 'ETA indisponible'
            : '+${eta.stop.minsFromPrev} min · dans ~${eta.minutesFromReport} min';
        trailing = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text('ETA', style: TextStyle(fontSize: 10)),
            Text(eta.etaLabel,
                style: TextStyle(
                    fontSize: 16,
                    color: lineColor,
                    fontWeight: FontWeight.bold)),
          ],
        );
      case StopState.unknown:
        dotColor = lineColor.withValues(alpha: 0.5);
        subtitle = eta.stop.minsFromPrev == 0
            ? 'Terminus de départ'
            : '+${eta.stop.minsFromPrev} min depuis l\'arrêt précédent';
        trailing = const Text('--:--', style: TextStyle(color: Colors.grey));
    }

    final isCurrent = eta.state == StopState.current;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Frise : trait vertical + pastille
          SizedBox(
            width: 56,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                      width: 3,
                      color: isFirst ? Colors.transparent : dotColor),
                ),
                Container(
                  width: isCurrent ? 28 : 22,
                  height: isCurrent ? 28 : 22,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: isCurrent
                      ? const Icon(Icons.directions_bus,
                          size: 15, color: Colors.white)
                      : Text('${eta.stop.stopOrder}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: Container(
                      width: 3,
                      color: isLast ? Colors.transparent : dotColor),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(eta.stop.name,
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.w500,
                        color: eta.state == StopState.passed
                            ? Colors.grey
                            : null,
                      )),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: trailing),
          ),
        ],
      ),
    );
  }
}
