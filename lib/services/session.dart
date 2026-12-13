/// Identifiant de l'utilisateur courant (version locale SQLite).
/// Sert au contrôle anti-spam et aux votes.
class Session {
  Session._();

  static const String currentUserId = 'local-device';
}
