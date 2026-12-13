import 'package:flutter/material.dart';

import '../models/report.dart';
import 'status_badge.dart';

/// Une carte qui affiche un signalement.
/// Si [onVote] est donné, on affiche aussi les boutons 👍 / 👎.
class ReportTile extends StatelessWidget {
  final Report report;
  final bool showLine; // afficher le code de la ligne ?
  final int myVote; // mon vote : 1, -1 ou 0
  final void Function(int value)? onVote;

  const ReportTile({
    super.key,
    required this.report,
    this.showLine = true,
    this.myVote = 0,
    this.onVote,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        // À gauche : le code de la ligne, ou l'icône de l'état
        leading: showLine
            ? CircleAvatar(child: Text(report.lineCode ?? '?'))
            : Icon(report.status.icon, color: report.status.color),

        // Le nom de l'arrêt
        title: Text(report.stopName ?? 'Arrêt'),

        // L'état, l'affluence et l'heure
        subtitle: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(status: report.status),
            CrowdIndicator(level: report.crowdLevel),
            Text(timeAgo(report.createdAt)),
          ],
        ),

        // À droite : les boutons de vote (seulement si onVote existe)
        trailing: onVote == null ? null : boutonsVote(),
      ),
    );
  }

  Widget boutonsVote() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(Icons.thumb_up,
              color: myVote == 1 ? Colors.green : Colors.grey),
          onPressed: () => onVote!(1),
        ),
        Text('${report.upvotes}'),
        IconButton(
          icon: Icon(Icons.thumb_down,
              color: myVote == -1 ? Colors.red : Colors.grey),
          onPressed: () => onVote!(-1),
        ),
        Text('${report.downvotes}'),
      ],
    );
  }
}
