import 'package:intl/intl.dart';

import '../models/bus_stop.dart';
import '../models/report.dart';


enum StopState { passed, current, upcoming, unknown }


class StopEta {
  final BusStop stop;
  final StopState state;
  final DateTime? eta;
  final int minutesFromReport;

  const StopEta({
    required this.stop,
    required this.state,
    this.eta,
    this.minutesFromReport = 0,
  });

  String get etaLabel => eta == null ? '--:--' : EtaCalculator.formatTime(eta!);
}



class EtaCalculator {
  EtaCalculator._();

  static final _hhmm = DateFormat('HH:mm');
  static String formatTime(DateTime t) => _hhmm.format(t);


  static List<StopEta> compute(List<BusStop> stops, Report? report) {
    if (report == null) {
      return [for (final s in stops) StopEta(stop: s, state: StopState.unknown)];
    }

    final reportedIndex = stops.indexWhere((s) => s.id == report.stopId);
    if (reportedIndex == -1) {
      return [for (final s in stops) StopEta(stop: s, state: StopState.unknown)];
    }

    final busBlocked = report.status == BusStatus.panne;
    final delayMinutes = report.status == BusStatus.retard ? 3 : 0;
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

          eta: busBlocked
              ? null
              : report.createdAt.add(Duration(minutes: cumulative + delayMinutes)),
          minutesFromReport: cumulative,
        ));
      }
    }
    return result;
  }
}
