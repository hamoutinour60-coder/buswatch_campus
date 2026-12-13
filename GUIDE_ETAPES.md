# Guide pas à pas : groupe de 3 (SQLite, sans Firebase)

## 1. Projet
```bash
flutter create --org ma.est.nador --platforms android buswatch_app
```
Copier `lib/`, `test/` et `pubspec.yaml` dans `buswatch_app` (remplacer), puis :
```bash
cd buswatch_app
flutter pub get
flutter analyze      # aucune "error" attendue (les "info" ne bloquent pas)
```

## 2. Lancer et tester
```bash
flutter devices      # vérifier l'émulateur ou le téléphone
flutter run
flutter test
```
Scénario de démo :
1. Rechercher « Cité » : les lignes qui passent par Cité U apparaissent.
2. Ouvrir **L1**, puis Signaler : *Centre-Ville*, *Passage*, affluence 2.
3. Le bus est affiché à Centre-Ville, avec l'ETA de Bibliothèque à +6 min, de Cité U à +14 min, etc.
4. Signaler à nouveau L1 tout de suite : l'**anti-spam** bloque, avec un compte à rebours de 2 min.
5. (Bonus) Statistiques via l'icône 📊, votes 👍 / 👎 dans l'historique d'une ligne.

## 3. GitHub
Le chef Git :
```bash
git init
git add .
git commit -m "chore: projet Flutter initial"
git branch -M main
git remote add origin https://github.com/<vous>/buswatch_campus.git
git push -u origin main
```
GitHub → Settings → Collaborators → ajouter les 2 autres membres.

Chaque membre :
```bash
git clone https://github.com/<vous>/buswatch_campus.git
cd buswatch_campus
git checkout -b feat/eta-sqlite
git add .
git commit -m "feat: calcul de l'ETA"
git push -u origin feat/eta-sqlite
```
Ensuite, sur GitHub : Pull request → Merge dans `main`.

| Membre | Fichiers | Branche |
|---|---|---|
| 1 | `models/*`, `data/*` | `feat/sqlite-data` |
| 2 | `screens/home_screen.dart`, `screens/stats_screen.dart`, `widgets/*` | `feat/ui-home` |
| 3 | `services/*`, `screens/line_detail_screen.dart`, `screens/add_report_screen.dart`, `test/*` | `feat/eta-sqlite`, `feat/report-form` |

💡 Chaque membre doit pouvoir expliquer son code le jour de la soutenance.

## 4. APK
```bash
flutter build apk --release
```
➜ `build/app/outputs/flutter-apk/app-release.apk` : à installer et tester sur un vrai téléphone avant mercredi.

## Planning
| Jour | À faire |
|---|---|
| Dim 13 | Projet qui tourne + GitHub |
| Lun 14 | Branches de chacun, merges, APK |
| Mar 15 | Captures, rapport PDF, slides, répétition de la démo |
| Mer 16 | Soutenance 🎤 |
