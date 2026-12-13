import 'package:intl/intl.dart';

import '../models/bus_stop.dart';
import '../models/report.dart';

/// Situation d'un arrêt par rapport au dernier bus signalé.
enum StopState { passed, current, upcoming, unknown }

/// Résultat du calcul pour un arrêt.
class StopEta {
  final BusStop stop;
  final StopState state;
  final DateTime? eta; // null si inconnu, déjà passé, ou bus en panne
  final int minutesFromReport; // minutes cumulées depuis l'arrêt signalé

  const StopEta({
    required this.stop,
    required this.state,
    this.eta,
    this.minutesFromReport = 0,
  });

  String get etaLabel => eta == null ? '--:--' : EtaCalculator.formatTime(eta!);
}

/// Algorithme d'ETA :
/// à partir de l'arrêt signalé et de l'heure du signalement,
/// on additionne les durées inter-arrêts (mins_from_prev).
///
/// Exemple du cahier des charges :
///   bus signalé à Centre-Ville (arrêt 2) à 08:10
///   Bibliothèque : 08:10 + 6 = 08:16
///   Cité U       : 08:16 + 8 = 08:24
///   Faculté      : 08:24 + 4 = 08:28
class EtaCalculator {
  EtaCalculator._();

  static final _hhmm = DateFormat('HH:mm');
  static String formatTime(DateTime t) => _hhmm.format(t);

  /// [stops] doit être trié par stop_order.
  /// [report] = dernier signalement récent de la ligne (ou null).
  static List<StopEta> compute(List<BusStop> stops, Report? report) {
    if (report == null) {
      return [for (final s in stops) StopEta(stop: s, state: StopState.unknown)];
    }

    final reportedIndex = stops.indexWhere((s) => s.id == report.stopId);
    if (reportedIndex == -1) {
      return [for (final s in stops) StopEta(stop: s, state: StopState.unknown)];
    }

    final busBlocked = report.status == BusStatus.panne;
    final result = <StopEta>[];
    var cumulative = 0;

    for (var i = 0; i < stops.length; i++) {
      final stop = stops[i];
      if (i < reportedIndex) {
        result.add(StopEta(stop: stop, state: StopState.passed));
      } else if (i == reportedIndex) {
        result.add(StopEta(
          stop: stop,
          state: StopState.current,
          eta: report.createdAt,
        ));
      } else {
        cumulative += stop.minsFromPrev;
        result.add(StopEta(
          stop: stop,
          state: StopState.upcoming,
          // En panne : pas d'ETA fiable
          eta: busBlocked
              ? null
              : report.createdAt.add(Duration(minutes: cumulative)),
          minutesFromReport: cumulative,
        ));
      }
    }
    return result;
  }
}
