import 'package:flutter/material.dart';

import '../models/report.dart';
import '../services/eta_calculator.dart';
import 'status_badge.dart';

/// Une ligne du fil de signalements.
/// Si [onVote] est fourni, affiche les boutons +1 / -1.
class ReportTile extends StatelessWidget {
  final Report report;
  final bool showLine;
  final int myVote; // -1, 0, +1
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
    final lineColor = report.lineColorHex == null
        ? Theme.of(context).colorScheme.primary
        : Color(int.parse('FF${report.lineColorHex!.replaceAll('#', '')}',
            radix: 16));

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (showLine && report.lineCode != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: lineColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      report.lineCode!,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    report.stopName ?? 'Arrêt #${report.stopId}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  EtaCalculator.formatTime(report.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                StatusBadge(status: report.status),
                const SizedBox(width: 10),
                CrowdIndicator(level: report.crowdLevel),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    timeAgo(report.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (onVote != null) ..._voteButtons(context),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _voteButtons(BuildContext context) {
    const green = Color(0xFF16A34A);
    const red = Color(0xFFDC2626);
    return [
      _VoteButton(
        icon: Icons.thumb_up_alt_outlined,
        activeIcon: Icons.thumb_up_alt,
        count: report.upvotes,
        active: myVote == 1,
        color: green,
        tooltip: 'Confirmer (+1)',
        onTap: () => onVote!(1),
      ),
      _VoteButton(
        icon: Icons.thumb_down_alt_outlined,
        activeIcon: Icons.thumb_down_alt,
        count: report.downvotes,
        active: myVote == -1,
        color: red,
        tooltip: 'Signaler faux (-1)',
        onTap: () => onVote!(-1),
      ),
    ];
  }
}

class _VoteButton extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final int count;
  final bool active;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _VoteButton({
    required this.icon,
    required this.activeIcon,
    required this.count,
    required this.active,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? activeIcon : icon,
                  size: 18, color: active ? color : Colors.grey),
              const SizedBox(width: 2),
              Text('$count',
                  style: TextStyle(
                      fontSize: 12, color: active ? color : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}
