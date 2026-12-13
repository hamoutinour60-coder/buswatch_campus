# 🚌 BusWatch Campus

Application mobile collaborative **Flutter / Dart** de suivi des bus universitaires et d'estimation des heures d'arrivée (**ETA**) aux arrêts.

> Module Développement Mobile · Filière ILCS · Semestre 3 · Département IT2I
> **Groupe de 3 étudiants** : socle de base (SQLite)

---

## 👥 Équipe

| Membre | Rôle principal | Branche(s) |
|---|---|---|
| Nour HAMOUTI | Écran d'accueil, recherche, widgets, statistiques · création du dépôt GitHub · slides | `feat/ui-home` |
| Meriem OUALI | Données : modèles, SQLite, jeu de données, dépôt · README · APK | `feat/sqlite-data` |
| Maha AKOUCHAM | Détail de ligne, calcul d'ETA, signalement + anti-spam, tests · rapport PDF | `feat/eta-sqlite`, `feat/report-form` |

---

## ✨ Fonctionnalités

**Socle de base**
- Base locale **SQLite** avec jeu de données initial : 4 lignes, 5 à 7 arrêts par ligne.
- **Accueil** : liste des lignes, recherche par ligne **ou** par arrêt (sans tenir compte des accents), derniers signalements.
- **Détail d'une ligne** : frise des arrêts ordonnés, position du dernier bus signalé, **ETA** pour les arrêts suivants.
- **Signalement rapide** en 4 choix : ligne, arrêt, état (`PASSAGE`, `COMPLET`, `RETARD`, `PANNE`), affluence (1 à 3).
- **Anti-spam** : un étudiant ne peut pas re-signaler la même ligne pendant **2 minutes** (compte à rebours affiché).

**Bonus**
- Confirmation / signalement faux (+1 / −1), masquage automatique à 3 votes négatifs.
- Écran statistiques (`fl_chart`) : affluence par tranche horaire, répartition des états.

---

## 🧮 Calcul de l'ETA

L'ETA additionne les durées inter-arrêts (`mins_from_prev`) à partir de l'heure du dernier signalement :

```
Bus signalé à Centre-Ville (arrêt 2) à 08:10
  Bibliothèque : 08:10 + 6 min = 08:16
  Cité U       : 08:16 + 8 min = 08:24
  Faculté      : 08:24 + 4 min = 08:28
```

- Seuls les signalements de **moins d'1 heure** sont utilisés.
- Les arrêts avant l'arrêt signalé sont marqués « Déjà passé ».
- État `PANNE` : l'ETA est suspendue.
- Code : `lib/services/eta_calculator.dart`, tests dans `test/eta_calculator_test.dart`.

---

## 🏗️ Architecture

```
UI (screens / widgets)
        │
        ▼
Services (ETA, anti-spam)
        │
        ▼
BusRepository (lib/data) ──► SQLite (sqflite)
```

```
lib/
├── main.dart                     # Point d'entrée + thème
├── models/
│   ├── bus_line.dart             # toMap() / fromMap()
│   ├── bus_stop.dart
│   └── report.dart               # + enum BusStatus
├── data/
│   ├── db_helper.dart            # Création des tables SQLite
│   ├── demo_seeder.dart          # Jeu de données initial
│   └── bus_repository.dart       # Toutes les requêtes
├── services/
│   ├── eta_calculator.dart       # Algorithme d'ETA
│   ├── anti_spam_service.dart    # Délai de 2 minutes
│   └── session.dart              # Utilisateur courant
├── screens/
│   ├── home_screen.dart
│   ├── line_detail_screen.dart
│   ├── add_report_screen.dart
│   └── stats_screen.dart
└── widgets/
    ├── line_card.dart
    ├── report_tile.dart
    └── status_badge.dart
```

### Données

| Table SQLite | Colonnes |
|---|---|
| `bus_lines` | `id`, `code`, `name`, `color_hex` |
| `bus_stops` | `id`, `line_id` → bus_lines, `name`, `stop_order`, `mins_from_prev` |
| `reports` | `id`, `line_id`, `stop_id`, `status`, `crowd_level`, `created_at` (ISO-8601), `author_id`, `upvotes`, `downvotes` |
| `report_votes` | `report_id`, `user_id`, `value` (−1 / +1) |

---

## 📦 Packages

| Package | Rôle |
|---|---|
| `sqflite`, `path` | Base locale SQLite |
| `intl` | Formatage des heures `HH:mm` |
| `fl_chart` | Graphiques (statistiques) |

---

## 🚀 Lancer le projet

Prérequis : Flutter SDK (stable), Android Studio + un émulateur ou un téléphone Android.

```bash
git clone https://github.com/<organisation>/buswatch_campus.git
cd buswatch_campus
flutter pub get
flutter run
```

### Tests

```bash
flutter test
```

### Générer l'APK

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

---

## 🌿 Organisation Git

- `main` : version stable, uniquement via des merges.
- Une branche par fonctionnalité : `feat/sqlite-data`, `feat/ui-home`, `feat/eta-sqlite`, `feat/report-form`.
- Messages de commit clairs : `feat: calcul de l'ETA`, `fix: anti-spam sur la même ligne`, `docs: README`.
