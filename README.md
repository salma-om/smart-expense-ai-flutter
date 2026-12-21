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

- **Assistant** (icône robot en haut de chaque page) : questions en français
  sur ses dépenses et planification du budget par catégorie, avec
  confirmation, par des règles locales. Option : conseils rédigés par un
  assistant en ligne (backend RAG + Gemini), désactivé par défaut. Voir la
  section « Assistant : règles locales et Gemini » ci-dessous.

- **Limites par catégorie** : créées avec l'Assistant. Alertes de dépassement
  sur l'accueil et dans Statistiques, liste et suppression dans Paramètres.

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



## Assistant : règles locales et Gemini

Ouvrir l'assistant avec l'**icône robot** en haut à droite, sur chaque page.
Un seul assistant, **deux moteurs** (`lib/providers/chat_provider.dart`) :

| Question | Moteur | Mention affichée |
|---|---|---|
| Chiffres (total, budget restant, catégorie principale, comparaison) et planification du budget | **Règles locales**, sur le téléphone | « simulation locale » (+ « résultat illustratif » sur la proposition) |
| Question non comprise par les règles, ou demande de conseil (« comment économiser… ») | **Assistant en ligne** (backend RAG + Gemini), **seulement s'il est activé** dans Paramètres | « Réponse générée par IA (Gemini) · conseils généraux, peut contenir des erreurs » |

- **Gemini ne calcule jamais et n'enregistre jamais rien.** Il reçoit
  seulement la question et les totaux du mois concerné, calculés par
  `expense_calculator.dart` (mêmes chiffres que Statistiques), jamais le
  détail des dépenses.
- **Désactivé par défaut** (et à chaque démarrage) : Paramètres →
  « Assistant en ligne (Gemini) ».
- **Repli** : si le backend est arrêté ou sans internet, la réponse locale
  s'affiche avec le message « Assistant en ligne indisponible ».
- La conversation est effacée au changement de compte.

### Lancer l'assistant en ligne (facultatif)

Le backend Python est décrit dans `backend/README.md` (clé gratuite Google
AI Studio dans `backend/.env`, **jamais commitée** : `.env` est ignoré par
git). En résumé :

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env      # puis coller sa clé dans .env
python -m app.ingest              # indexe assets/knowledge/*.md
uvicorn app.main:app --host 127.0.0.1 --port 8000
```

- **Émulateur Android** : l'application appelle `http://10.0.2.2:8000`
  (le PC vu depuis l'émulateur).
- **Vrai téléphone (USB)** : lancer `adb reverse tcp:8000 tcp:8000`, puis
  l'application joint le backend du PC. Ne pas ouvrir le serveur au Wi-Fi.

### Moteur local : comment il fonctionne

Chaque message passe par 5 étapes (`lib/services/chatbot_service.dart`) :

1. **Nettoyer** : minuscules, sans accents ni ponctuation, pluriel simple
   retiré (« Transports ? » devient `transport`).
2. **Détecter l'intention** : on compte les mots-clés trouvés pour chaque
   intention (`lib/data/chatbot_rules.dart`). L'intention qui en a le plus
   gagne. En cas d'égalité, un ordre de priorité fixe départage. Sans aucun
   mot-clé, l'intention est `inconnu` : message d'aide et 3 exemples
   cliquables.
3. **Extraire** la catégorie (nom, synonyme, ou mot-clé du dictionnaire
   `CategoryRule` existant), la période (« ce mois », « mois dernier »,
   « en novembre ») et le montant (« 2 000 MAD », « 1500 dh »).
4. **Calculer** avec `lib/services/expense_calculator.dart`. Ce fichier
   appelle les fonctions de l'écran Statistiques, sans recopier de
   formule : le chatbot donne donc toujours les mêmes chiffres.
5. **Répondre** avec une phrase type remplie avec les chiffres.

| Intention | Exemple |
|---|---|
| `total_categorie` | « Combien j'ai dépensé en transport ce mois ? » |
| `budget_restant` | « Combien il me reste sur mon budget ? » |
| `categorie_dominante` | « Où je dépense le plus ? » |
| `comparaison` | « Compare avec le mois dernier » |
| `planifier_budget` | « J'ai un budget de 2000 MAD » |
| `aide` | « Que peux-tu faire ? » |

**Planification du budget** (`lib/services/budget_planner_service.dart`) :
la répartition par défaut est Alimentation 35 %, Transport 15 %, Études 15 %,
Logement & charges 15 %, Loisirs 10 %, Épargne & imprévus 10 %. Les parts
s'ajustent par pas de 5 %. Le calcul se fait au centime près : la somme des
lignes est toujours égale au budget. **Rien n'est enregistré avant
« Valider »** (ou « oui »). Le budget mensuel existant n'est remplacé que si
l'utilisateur coche la case prévue. Les limites sont enregistrées dans la
table `category_budgets` (modèle `CategoryBudget`, séparé du budget mensuel).

Ajouter une langue (arabe, darija) : créer un nouvel objet
`ChatLanguageRules` dans `chatbot_rules.dart` et l'ajouter à
`kChatLanguages`. Le nettoyage garde déjà les lettres arabes.

**Limites connues** : la négation n'est pas comprise (« je n'ai rien
dépensé ») ; le chatbot traite 3 catégories par message au maximum ; un seul
montant par demande de planification ; l'historique de conversation n'est
pas enregistré (il disparaît à la déconnexion).

### Comment le tester

Dans l'application :

1. Ajouter quelques dépenses de démonstration (par exemple « Taxi » 30 MAD,
   « Restaurant » 80 MAD).
2. Icône **Assistant** en haut : toucher un exemple, ou écrire
   « combien en transports ce mois ? ». Le total doit être le même que dans
   **Stats**.
3. Écrire « j'ai un budget de 1000 MAD », ajuster avec −/+ (Valider est
   désactivé si le total n'est pas 100 %), puis **Valider**.
4. Vérifier l'alerte « Limite dépassée » sur l'**Accueil** et dans **Stats**,
   et la liste des limites dans **Paramètres**.
5. Sans backend, écrire « comment économiser sur mes courses ? » : réponse
   locale (assistant en ligne désactivé). Avec le backend lancé et
   l'interrupteur activé dans Paramètres : réponse de Gemini, avec sa
   mention.

Tests automatiques du chatbot :

```bash
flutter test test/chatbot_rules_test.dart           # nettoyage, dictionnaire
flutter test test/chatbot_service_test.dart         # intentions, réponses, confirmation
flutter test test/budget_planner_service_test.dart  # répartition (somme = budget)
flutter test test/expense_calculator_test.dart      # mêmes calculs que Statistiques
flutter test test/chat_screen_test.dart             # écran, carte, même total que Stats
flutter test test/chat_provider_test.dart           # 2 moteurs, repli, Gemini désactivé
flutter test test/chat_stats_test.dart              # totaux envoyés à Gemini
flutter test test/category_budget_storage_test.dart # enregistrement des limites
flutter test test/category_limits_ui_test.dart      # alertes accueil / Stats / Paramètres
```

Les tests n'appellent jamais internet : le backend est remplacé par un faux
(`test/chat_test_helpers.dart`).

Décisions produit et plan technique : `docs/chatbot_decisions_produit.md`,
`docs/chatbot_implementation.md`. Comparaison des deux versions fusionnées :
`docs/comparaison_produit.md`, `docs/comparaison_technique.md`.

## Base de données

`smart_expense.db` — tables `users`, `expenses`, `budgets`, `user_session`,
et depuis la version 2 `category_budgets` (limites par catégorie, ajoutée
automatiquement à l'ouverture d'une base existante, sans toucher aux autres
tables).
Chaque compte ne voit que ses propres données.
Les budgets sont conservés après la fermeture de l’application. Les règles
personnalisées sont réinitialisées à la déconnexion ou au redémarrage.


## Tests

```bash
flutter analyze   # aucune erreur attendue
flutter test      # tous les tests doivent passer
```

Les spécifications et les plans de l'écran Statistiques et du chatbot local
sont dans `docs/`.
