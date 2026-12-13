import '../data/bus_repository.dart';
import 'session.dart';

/// Garde-fou anti-spam : un utilisateur ne peut pas publier deux
/// signalements sur la même ligne en moins de 2 minutes.
class AntiSpamService {
  AntiSpamService._();

  static const Duration cooldown = Duration(minutes: 2);

  /// Fonction pure (facile à tester) : temps restant avant de pouvoir
  /// re-signaler, ou null si c'est autorisé.
  static Duration? remaining(DateTime? lastReport, DateTime now) {
    if (lastReport == null) return null;
    final elapsed = now.difference(lastReport);
    if (elapsed >= cooldown) return null;
    return cooldown - elapsed;
  }

  /// Vérifie en base pour l'utilisateur courant.
  static Future<Duration?> remainingFor(int lineId) async {
    final last = await BusRepository.instance
        .lastReportTimeByUser(lineId, Session.currentUserId);
    return remaining(last, DateTime.now());
  }
}
