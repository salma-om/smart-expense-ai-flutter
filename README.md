# SmartExpense AI

Application Flutter de gestion de dépenses personnelles (MAD), avec comptes
locaux et base SQLite. Aucune donnée ne quitte le téléphone.

- Package : `smartexpense_dashboard`
- Application Android : `com.example.smart_expense_ai`

## Fonctionnalités

- **Connexion / inscription** : compte local, mot de passe haché (PBKDF2 + sel),
  session mémorisée au redémarrage, déconnexion.
- **Tableau de bord** : choix du mois, budget, total dépensé, reste, catégories,
  dernières dépenses.
- **Mes dépenses** : liste, tri, filtres (recherche, catégorie, dates), total.
- **Ajouter / modifier / supprimer** une dépense (bouton central « + », appui sur
  une ligne, glissement vers la gauche).
- **Catégorie suggérée** automatiquement par mots-clés (aucune IA réelle).

- **Paramètres** : budget par mois enregistré dans SQLite pour le compte
  connecté. Le tableau de bord affiche le même mois et le même budget.
  Les règles de catégorisation sont modifiables pendant la session.

- **Statistiques** : total du mois, totaux et parts par catégorie (la somme
  des catégories est égale au total), comparaison de deux mois (écarts en MAD
  et en %), jauge du budget avec reste ou dépassement, catégorie dominante et
  plus grosse dépense, détail d'une catégorie, anneau de répartition, évolution
  d'une catégorie sur 6 mois, observations par règles locales (étiquetées
  « simulation locale »).

## Prérequis

| Outil | Version testée |
|---|---|
| Flutter | 3.50.3 (canal stable), Dart ≥ 3.13.7 |
| JDK | 17 ou plus (testé avec 21) |
| Android SDK | installé via Android Studio, `flutter doctor` sans erreur |
| Appareil | téléphone Android (débogage USB activé) ou émulateur |

Versions Android fixées dans le dépôt (aucune action requise) : Android Gradle
Plugin 9.1.1, Gradle 9.3.1, Kotlin 2.4. Flutter 3.50 refuse un Android Gradle
Plugin inférieur à 9.1.1 : avec une version de Flutter plus ancienne, mettez
Flutter à jour (`flutter upgrade`) plutôt que de modifier ces versions.

**Plateformes** : Android (testé). iOS et macOS sont pris en charge par
`sqflite` mais non testés. Windows, Linux et le web ne sont pas pris en charge :
`sqflite` n'y fonctionne pas, la connexion échouerait.

## Installer et lancer

```bash
git clone https://github.com/salma-om/smart-expense-ai-flutter.git
cd smart-expense-ai-flutter
flutter pub get
flutter devices          # vérifier que le téléphone ou l'émulateur apparaît
flutter run              # ou : flutter run -d <id de l'appareil>
```

Pour produire seulement l'APK de test : `flutter build apk --debug`
(fichier `build/app/outputs/flutter-apk/app-debug.apk`).

Au premier lancement, créez un compte depuis l'écran d'inscription, puis
ajoutez quelques dépenses de démonstration. N'utilisez jamais de vraies
données bancaires.

## Configuration locale

Aucune : pas de clé d'API, pas de fichier `.env`, pas de
`google-services.json`. La base SQLite est créée sur l'appareil au premier
lancement. Flutter génère lui-même `android/local.properties` (chemin du SDK).

Après `flutter pub get`, git peut montrer comme modifiés des fichiers générés :
`GeneratedPluginRegistrant.*`, `generated_plugin_registrant.*`,
`generated_plugins.cmake`, et parfois `pubspec.lock` (selon votre version de
Flutter). **Ne les commitez pas** : ajoutez vos fichiers avec des chemins
précis (`git add lib/ test/ docs/`), jamais `git add .`.



## Base de données

`smart_expense.db` — tables `users`, `expenses`, `budgets`, `user_session`.
Chaque compte ne voit que ses propres données.
Les budgets sont conservés après la fermeture de l’application. Les règles
personnalisées sont réinitialisées à la déconnexion ou au redémarrage.


## Tests

```bash
flutter analyze   # aucune erreur attendue
flutter test      # tous les tests doivent passer
```

Les spécifications et le plan de l'écran Statistiques sont dans `docs/`.
