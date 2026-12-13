import 'dart:async';

import 'package:flutter/material.dart';

import '../data/bus_repository.dart';
import '../models/bus_line.dart';
import '../models/bus_stop.dart';
import '../models/report.dart';
import '../services/anti_spam_service.dart';
import '../services/session.dart';

/// Formulaire de signalement rapide : ligne, arrêt, état, affluence.
/// Renvoie `true` (Navigator.pop) si un signalement a été enregistré.
class AddReportScreen extends StatefulWidget {
  final int? initialLineId;
  const AddReportScreen({super.key, this.initialLineId});

  @override
  State<AddReportScreen> createState() => _AddReportScreenState();
}

class _AddReportScreenState extends State<AddReportScreen> {
  final _repo = BusRepository.instance;
  final _formKey = GlobalKey<FormState>();

  List<BusLine> _lines = [];
  List<BusStop> _stops = [];
  int? _lineId;
  int? _stopId;
  BusStatus _status = BusStatus.passage;
  int _crowd = 1;

  Duration? _cooldown; // temps restant (anti-spam) pour la ligne choisie
  Timer? _ticker;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final lines = await _repo.getLines();
    if (!mounted) return;
    setState(() => _lines = lines);
    if (widget.initialLineId != null) {
      await _selectLine(widget.initialLineId);
    }
  }

  Future<void> _selectLine(int? lineId) async {
    setState(() {
      _lineId = lineId;
      _stopId = null;
      _stops = [];
    });
    if (lineId == null) return;
    final stops = await _repo.getStops(lineId);
    if (!mounted) return;
    setState(() => _stops = stops);
    await _refreshCooldown();
  }

  /// Met à jour le compte à rebours anti-spam (toutes les secondes).
  Future<void> _refreshCooldown() async {
    final lineId = _lineId;
    if (lineId == null) return;
    final remaining = await AntiSpamService.remainingFor(lineId);
    if (!mounted) return;
    setState(() => _cooldown = remaining);
    _ticker?.cancel();
    if (remaining != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
        final r = await AntiSpamService.remainingFor(lineId);
        if (!mounted) return;
        setState(() => _cooldown = r);
        if (r == null) _ticker?.cancel();
      });
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return m > 0 ? '$m min ${s.toString().padLeft(2, '0')} s' : '$s s';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Contrôle anti-spam (vérifié en base au moment de l'envoi)
    final remaining = await AntiSpamService.remainingFor(_lineId!);
    if (!mounted) return;
    if (remaining != null) {
      setState(() => _cooldown = remaining);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: const Color(0xFFDC2626),
        content: Text('Anti-spam : tu as déjà signalé cette ligne. '
            'Réessaie dans ${_formatDuration(remaining)}.'),
      ));
      return;
    }

    setState(() => _saving = true);
    await _repo.addReport(Report(
      lineId: _lineId!,
      stopId: _stopId!,
      status: _status,
      crowdLevel: _crowd,
      createdAt: DateTime.now(),
      authorId: Session.currentUserId,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signalement publié. Merci !')),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final blocked = _cooldown != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Signaler un bus')),
      body: _lines.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 1. Ligne
                  Text('1. Ligne', style: textTheme.titleSmall),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    key: ValueKey('line-$_lineId'),
                    initialValue: _lineId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.route),
                      hintText: 'Choisir une ligne',
                    ),
                    items: [
                      for (final l in _lines)
                        DropdownMenuItem(
                          value: l.id,
                          child: Text('${l.code} · ${l.name}',
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: _selectLine,
                    validator: (v) => v == null ? 'Choisis une ligne' : null,
                  ),
                  const SizedBox(height: 16),

                  // 2. Arrêt
                  Text('2. Arrêt où tu vois le bus', style: textTheme.titleSmall),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    // La clé force la reconstruction quand la ligne change
                    key: ValueKey('stops-$_lineId-${_stops.length}'),
                    initialValue: _stopId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on),
                      hintText: 'Choisir un arrêt',
                    ),
                    items: [
                      for (final s in _stops)
                        DropdownMenuItem(
                          value: s.id,
                          child: Text('${s.stopOrder}. ${s.name}'),
                        ),
                    ],
                    onChanged: _stops.isEmpty
                        ? null
                        : (v) => setState(() => _stopId = v),
                    validator: (v) => v == null ? 'Choisis un arrêt' : null,
                  ),
                  const SizedBox(height: 16),

                  // 3. État
                  Text('3. État du bus', style: textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in BusStatus.values)
                        ChoiceChip(
                          avatar: Icon(s.icon,
                              size: 18,
                              color: _status == s ? Colors.white : s.color),
                          label: Text(s.label),
                          selected: _status == s,
                          selectedColor: s.color,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: _status == s ? Colors.white : null,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setState(() => _status = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Affluence
                  Text('4. Affluence', style: textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var level = 1; level <= 3; level++)
                        ChoiceChip(
                          label: Text('$level · ${crowdLabel(level)}'),
                          selected: _crowd == level,
                          onSelected: (_) => setState(() => _crowd = level),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  if (blocked)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timer, color: Color(0xFFDC2626)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Anti-spam : nouveau signalement possible sur '
                              'cette ligne dans ${_formatDuration(_cooldown!)}.',
                              style: const TextStyle(color: Color(0xFF991B1B)),
                            ),
                          ),
                        ],
                      ),
                    ),

                  FilledButton.icon(
                    onPressed: (_saving || blocked) ? null : _submit,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                    label: const Text('Publier le signalement'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                  ),
                ],
              ),
            ),
    );
  }
}
