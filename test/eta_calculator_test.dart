import 'package:buswatch_campus/models/bus_stop.dart';
import 'package:buswatch_campus/models/report.dart';
import 'package:buswatch_campus/services/anti_spam_service.dart';
import 'package:buswatch_campus/services/eta_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Ligne de l'exemple du cahier des charges
  const stops = [
    BusStop(id: 1, lineId: 1, name: 'Gare', stopOrder: 1, minsFromPrev: 0),
    BusStop(id: 2, lineId: 1, name: 'Centre-Ville', stopOrder: 2, minsFromPrev: 5),
    BusStop(id: 3, lineId: 1, name: 'Bibliothèque', stopOrder: 3, minsFromPrev: 6),
    BusStop(id: 4, lineId: 1, name: 'Cité U', stopOrder: 4, minsFromPrev: 8),
    BusStop(id: 5, lineId: 1, name: 'Faculté', stopOrder: 5, minsFromPrev: 4),
  ];

  Report reportAt(int stopId, BusStatus status) => Report(
        lineId: 1,
        stopId: stopId,
        status: status,
        crowdLevel: 2,
        createdAt: DateTime(2026, 12, 16, 8, 10),
        authorId: 'test',
      );

  group('EtaCalculator', () {
    test('exemple du cahier des charges : bus à Centre-Ville à 08:10', () {
      final etas = EtaCalculator.compute(stops, reportAt(2, BusStatus.passage));

      expect(etas[0].state, StopState.passed);
      expect(etas[1].state, StopState.current);
      expect(etas[1].etaLabel, '08:10');
      expect(etas[2].etaLabel, '08:16');
      expect(etas[3].etaLabel, '08:24');
      expect(etas[4].etaLabel, '08:28');
      expect(etas[4].minutesFromReport, 18);
    });

    test('sans signalement : tout est inconnu', () {
      final etas = EtaCalculator.compute(stops, null);
      expect(etas.every((e) => e.state == StopState.unknown), isTrue);
      expect(etas.every((e) => e.eta == null), isTrue);
    });

    test('bus en panne : pas d\'ETA pour les arrêts suivants', () {
      final etas = EtaCalculator.compute(stops, reportAt(2, BusStatus.panne));
      expect(etas[2].state, StopState.upcoming);
      expect(etas[2].eta, isNull);
    });
  });

  group('AntiSpamService', () {
    final now = DateTime(2026, 12, 16, 8, 10);

    test('aucun signalement précédent : autorisé', () {
      expect(AntiSpamService.remaining(null, now), isNull);
    });

    test('signalement il y a 30 s : bloqué 1 min 30', () {
      final r = AntiSpamService.remaining(
          now.subtract(const Duration(seconds: 30)), now);
      expect(r, const Duration(seconds: 90));
    });

    test('signalement il y a 2 min : autorisé', () {
      expect(
          AntiSpamService.remaining(
              now.subtract(const Duration(minutes: 2)), now),
          isNull);
    });
  });
}
