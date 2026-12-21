# Soutenance — démonstration (5 à 7 min) et choix techniques

Projet : SmartExpense AI — Flutter / Dart 3, gestion de dépenses étudiantes en MAD.
Ce document sert de conducteur pour la démo et de support pour la partie « répartition du travail + choix de widgets, navigation, gestion d'état ».

---

## 1. Conducteur de démonstration (6 min 30)

Préparer AVANT de commencer : compte de démo connecté, mois de décembre 2026 affiché, budget du mois défini (ex. 1 500 MAD), 2 à 3 dépenses déjà saisies. L'app rouvre sur la session mémorisée.

| Temps | Écran / action | Ce qu'on dit | Ce que le jury voit |
|---|---|---|---|
| 0:00 – 0:25 | Écran d'accueil (dashboard) | « SmartExpense AI : suivi des dépenses d'un étudiant en MAD, 100 % local sur le téléphone. Flutter, Provider, SQLite. » | Tableau de bord rempli : jauge budget, 4 tuiles, catégories, dernières dépenses |
| 0:25 – 0:50 | Déconnexion puis connexion avec le compte démo | « Connexion par compte local, mot de passe haché (PBKDF2 + sel), session mémorisée. Chaque compte ne voit que ses propres données. » | Écran de connexion → retour au dashboard |
| 0:50 – 1:00 | Bouton central « + » | « Le bouton central ouvre le formulaire par-dessus l'onglet courant. » | Formulaire « Nouvelle dépense » |
| 1:00 – 2:10 | **SAISIE 1** : description `Taxi vers ENIAD`, montant `30` | « Je tape une description : le moteur de mots-clés reconnaît “taxi”. C'est un **traitement simulé localement**, pas un modèle IA embarqué. » (puis effacer et taper `Restaurant` → la suggestion passe à Alimentation ; remettre `Taxi vers ENIAD`) | La carte de suggestion affiche « Transport » et se met à jour à chaque frappe |
| 2:10 – 2:40 | Enregistrer | « La catégorie est pré-remplie automatiquement ; on peut aussi en choisir une à la main, elle prime sur la suggestion. » | SnackBar « Dépense ajoutée. » puis retour dashboard |
| 2:40 – 3:10 | **SAISIE 2** : `Achat divers`, montant `250`, catégorie choisie manuellement | Montrer au passage la validation : enregistrer avec description vide → « La description est obligatoire. » | Message d'erreur rouge, note ambre « Ta catégorie manuelle prime sur la suggestion. » |
| 3:10 – 3:45 | **RÉSULTAT** sur le dashboard | « Le provider a recalculé total dépensé, reste estimé, reste par jour, répartition par catégorie et statut du budget (vert < 80 %, orange 80–100 %, rouge > 100 %). » Si le budget est dépassé : « alerte visuelle et bandeau de dépassement. » | Tuiles, jauge et catégories à jour instantanément ; bandeau rouge si dépassement |
| 3:45 – 4:25 | **MODIFICATION** : appui sur une ligne des « Dernières dépenses » (ou onglet Dépenses → appui sur une ligne) | « Le même formulaire sert à l'ajout et à la modification : il est pré-rempli. Je change la catégorie ou le montant, j'enregistre. » | Formulaire « Modifier la dépense », SnackBar « Modifications enregistrées. », totaux recalculés |
| 4:25 – 5:05 | **FILTRAGE** : onglet Dépenses → recherche `taxi`, catégorie `Transport`, dates Du/Au, tri | « Les filtres sont stockés dans le provider ; la liste **et** le total sont recalculés, sans toucher aux données. Le bouton “Effacer les filtres” n'apparaît que si un filtre est actif. » Supprimer une ligne par glissement vers la gauche juste avant. | Compteur « n dépense(s) » + montant à jour ; état vide propre si aucun résultat ; suppression `Dismissible` avec SnackBar |
| 5:05 – 5:35 | Onglet Paramètres : budget du mois + règles de catégorisation | « Le budget est enregistré dans SQLite par compte et par mois ; il pilote la jauge du dashboard et des statistiques. Les règles sont modifiables en session : j'ajoute “tacos → Alimentation” et la suggestion du formulaire la prend en compte immédiatement. » | Budget enregistré, liste des règles ; (option : rouvrir le formulaire pour montrer l'effet) |
| 5:35 – 6:15 | Onglet Stats | « Total de la période, jauge budget, catégorie dominante, plus grosse dépense. Le total par catégorie est égal au total général. Comparaison avec le mois précédent, anneau de répartition, courbe sur 6 mois ; les observations portent la mention simulation locale. Un appui sur une catégorie ouvre le détail des dépenses. » | Cartes stats, comparaison, donut, courbe, bottom sheet de détail |
| 6:15 – 6:40 | (Bonus, seulement si le backend est lancé) icône assistant | « Assistant RAG : la question part avec les agrégats du mois uniquement, jamais le détail des dépenses. » Question suggérée : « Où en est mon budget ce mois-ci ? » | Bulle « L'assistant réfléchit… » puis réponse |
| 6:40 – 7:00 | Conclusion | « 8 fichiers de tests couvrent le dashboard, les filtres, les statistiques et les règles ; `flutter test` passe. » | — |

### Plan B (si quelque chose ne marche pas)

- **Backend non lancé / pas de réseau** : ne pas ouvrir l'assistant, le mentionner à l'oral comme bonus (« il faut le backend FastAPI lancé à côté »). L'application reste 100 % fonctionnelle sans lui.
- **Émulateur lent** : préparer la démo sur un appareil physique ; l'app ne dépend pas du réseau.
- **Bug pendant la modification** : revenir à l'onglet Dépenses, montrer le filtre puis le swipe de suppression — le reste du scénario tient debout sans cette étape.

---

## 2. Répartition du travail entre membres

> Compléter la colonne « Membre » avec les noms exacts (les lots ci-dessous correspondent aux branches / dossiers du dépôt). Le tableau de bord est le lot de Ghizlane.

| Lot | Fichiers principaux | Membre | Présenté en démo |
|---|---|---|---|
| Comptes + base SQLite multi-utilisateurs | `lib/data/database_helper.dart`, `lib/providers/auth_provider.dart`, `lib/screens/auth_screen.dart` | _à compléter_ | étape connexion (0:25) |
| Tableau de bord (affichage seul) + calculs du provider | `lib/screens/dashboard_screen.dart`, `lib/widgets/dashboard/*`, `lib/providers/expense_provider.dart` (calculs budget, catégories, pourcentages) | Ghizlane | étapes résultat (3:10) et son propre temps de parole |
| Ajout / modification / suppression + catégorisation par mots-clés | `lib/screens/add_expense_screen.dart`, `lib/data/category_rules.dart`, `lib/data/expense_settings.dart`, `lib/utils/dashboard_helpers.dart` | _à compléter_ | saisie (1:00) et modification (3:45) |
| Mes dépenses + filtres | `lib/screens/expenses_screen.dart`, `lib/widgets/filter_bar.dart`, `lib/widgets/expense_tile.dart` | _à compléter_ | filtrage (4:25) |
| Paramètres (budget + règles) | `lib/screens/settings_screen.dart`, `lib/widgets/budget_panel.dart`, `lib/widgets/rule_dictionary.dart` | _à compléter_ | paramètres (5:05) |
| Statistiques | `lib/screens/statistics_screen.dart`, `lib/services/stats_*.dart`, `lib/services/chart_data.dart`, `lib/widgets/stats/*` | _à compléter_ | stats (5:35) |
| Assistant RAG (bonus) | `lib/screens/chatbot/chatbot_screen.dart`, `lib/providers/chat_provider.dart`, `lib/services/chat_api_service.dart`, `backend/` | _à compléter_ | bonus (6:15) |
| Intégration, design, navigation, tests | `lib/main.dart`, `lib/screens/main_shell.dart`, `lib/theme/app_theme.dart`, `lib/widgets/app_top_bar.dart`, `test/*` | _à compléter_ | toute la démo |

**Découpage de la parole (exemple pour 4 membres, 6 min 30)** : intro + navigation/gestion d'état 1 min (membre A) · saisie + résultat + modification 2 min (membre B, dashboard) · filtrage + paramètres 1 min 30 (membre C) · stats + assistant + conclusion 2 min (membre D). Chacun présente le lot dont il est responsable.

**Idée directrice de la répartition** : une fonctionnalité = un écran + ses widgets + ses tests ; tout le monde passe par le même `ExpenseProvider` (un seul provider pour toute l'app), ce qui a permis de fusionner les branches sans réécrire les écrans.

---

## 3. Choix de widgets

- **`StatelessWidget` par défaut, `StatefulWidget` seulement pour l'état local d'interface** : un écran qui affiche des données du provider reste `StatelessWidget` (`DashboardScreen`, `ExpensesScreen`, `SettingsScreen`) ; seuls le formulaire (`TextEditingController`, date, catégorie sélectionnée), le shell (onglet actif), la barre de filtres (contrôleur du champ recherche), l'écran stats (mois choisi) et la page connexion (champs + mode connexion/inscription) sont `StatefulWidget`.
- **Écoute ciblée** : `context.watch<ExpenseProvider>()` dans le `build` des écrans, `Consumer<ChatProvider>` dans l'assistant ; `context.read` pour appeler une méthode sans reconstruire.
- **Mise en page** : `Scaffold` + `SafeArea` + `Center` + `ConstrainedBox(maxWidth: 560)` pour rester lisible sur tablette ; `ListView` / `SingleChildScrollView` + `Column` ; cartes `Container` avec `BoxDecoration` (rayon 16–18, bordure `AppColors.line`) plutôt que des `Card` par défaut, pour coller à la maquette.
- **Thème Material 3** (`AppTheme.light`) : `ColorScheme.fromSeed` + `copyWith`, `TextTheme` compact, thèmes globaux `filledButtonTheme`, `outlinedButtonTheme`, `snackBarTheme` (flottant, fond encre) ; couleurs d'app via l'extension `context.colors` (`AppColorsOnContext`).
- **Composants réutilisables** : `AppTopBar` (`PreferredSizeWidget`, hauteur 58, logo + assistant + action à droite), `MonthSelector` (flèches + `AlertDialog` année/grille 12 mois, réutilisé par le dashboard, les stats et les paramètres), `DashboardPanel`, `SectionHeader`, `ExpenseTile`, `FilterBar`.
- **Saisie** : `TextField` + `TextEditingController` (description, montant, recherche) ; `DropdownButton` sous `InputDecorator` + `DropdownButtonHideUnderline` pour un style uniforme ; `showDatePicker` natif ; `showDialog` pour l'édition des règles, la confirmation de suppression et le choix du mois.
- **Liste et gestes** : `Dismissible` direction `endToStart` avec `ValueKey(id)` pour la suppression au glissement ; `InkWell`/`InkResponse` pour le tap sur une ligne (→ modification).
- **Graphiques et jauge sans dépendance externe** : `CustomPaint` / `CustomPainter` pour la jauge budget, l'anneau des catégories, la courbe d'évolution et même la bordure pointillée des paramètres ; `FractionallySizedBox`/`Container` pour les barres de répartition.
- **Animations** : `AnimatedBuilder` + `AnimationController` pour les trois points « L'assistant réfléchit… » ; `SnackBar` flottante pour les retours d'action.
- **Accessibilité** : `Semantics(selected / button / label)` sur les onglets et le bouton « Ajouter », `tooltip` sur les `IconButton`.
- **`Key` dédiées pour les tests** (`tab-*`, `tab-add`, `month-selector`, `previous-month`, `assistant-button`, `chat-input`, `chat-send`…) et `ValueKey` par mois/dépense pour que Flutter ne confonde pas deux widgets.

---

## 4. Choix de navigation

- **Pas de package de routage** (pas de `go_router`, pas de routes nommées) : l'app est petite, tout tient dans `MaterialApp(home: _RootGate())`.
- **`_RootGate` (StatefulWidget)** : seule porte d'entrée. Il lit `AuthProvider.status` et aiguille avec un `switch` — `checking` → `CircularProgressIndicator` (pendant la restauration de session), `signedOut` → `AuthScreen`, `signedIn` → `MainShell`. `init()` est appelé dans `initState`.
- **Onglets : `MainShell` + `IndexedStack`** (et non `BottomNavigationBar` + `Navigator` imbriqués). Quatre onglets (Accueil, Dépenses, Stats, Paramètres) gardent leur état quand on change d'onglet. La barre du bas est un widget maison `_BottomBar` à 5 positions : l'onglet « + » central (position 2) n'est jamais « sélectionné » — le mapping `_barIndex` traduit l'index logique (0–3) vers la position de la barre (0, 1, 3, 4). Un tap sur « + » ouvre le formulaire en `Navigator.push`, il ne change pas d'onglet.
- **Pages poussées par-dessus** : `AddExpenseScreen` (ajout sans argument, modification avec `expense:`), `ChatbotScreen`. Toutes deux avec `MaterialPageRoute` et `Navigator.pop()` ; bouton retour rond en haut à droite. Pas de `pushReplacement` : la pile reste simple.
- **Le dashboard est en affichage seul** : il ne navigue pas lui-même, il reçoit des callbacks du shell (`onEditExpense`, `onSeeAllExpenses`, `onSeeAllCategories`, `onOpenSettings`) ; c'est `MainShell` qui décide (`_go`, `_openEditor`, `_openBudgetSettings`). Le formulaire rend la main par `navigator.pop()`.
- **Retour utilisateur** : `SnackBar` après chaque action (ajout, modification, suppression, budget, règle) ; `FocusScope.unfocus()` avant de changer d'onglet pour fermer le clavier.

---

## 5. Choix de gestion d'état

- **Provider + `ChangeNotifier`** (package `provider`) : trois providers déclarés dans un `MultiProvider` (`lib/main.dart`) — `ExpenseProvider` (données + filtres + calculs), `AuthProvider` (session), `ChatProvider` (messages assistant). Pas de Riverpod ni Bloc : une seule dépendance, lisible par toute l'équipe, et des providers instanciables sans base pour les tests (`ExpenseProvider()` en mode mémoire).
- **Un seul `ExpenseProvider` pour toute l'application** : tous les écrans lisent et modifient le même état ; quand un écran appelle `add/update/deleteExpense/setBudget/setCategory…`, l'appel à `notifyListeners()` reconstruit automatiquement le dashboard, la liste, les stats et les paramètres. C'est ce qui donne « l'état mis à jour » sans code de synchronisation entre écrans.
- **Toute la logique métier est dans le provider** : totaux du mois, reste, reste par jour, statut du budget (`BudgetStatus.noBudget / safe / warning / over`, seuils 80 % et 100 %), répartition par catégorie avec pourcentages au plus fort reste (somme = 100 %), `normalizeCategory` (« Non classée »). Les widgets ne calculent rien, ils affichent.
- **Encapsulation** : listes et maps exposées en lecture seule (`List.unmodifiable`, `Map.unmodifiable`) ; les mutations passent par des méthodes dédiées. Les filtres de « Mes dépenses » vivent dans le provider (`_search`, `_category`, `_from`, `_to`, `_newestFirst`) ; le getter `expenses` renvoie la liste filtrée et triée, `total` en est la somme. Les filtres ne touchent jamais aux données.
- **Persistance SQLite** : `DatabaseHelper` (singleton, `sqflite`) — tables `users` (email unique, mot de passe haché PBKDF2 + sel), `expenses`, `budgets` (`UNIQUE(user_id, month, year)`), `user_session`. Les méthodes du provider mettent à jour la mémoire puis enregistrent en base (asynchrone, non bloquant). Toutes les requêtes filtrent par `user_id`.
- **Isolation entre comptes** : `AuthProvider.login` → `_expenses.loadForUser(userId)` (charge seulement ses dépenses et budgets) ; `logout()` → `clearSession` + `ExpenseProvider.clear()` (vide la mémoire). Les règles de catégorisation personnalisées vivent dans `ExpenseSettings`, en mémoire de session uniquement.
- **État local vs état partagé** : ce qui appartient à un seul écran (texte en cours de frappe, champ date du formulaire, onglet actif, mois affiché en stats) reste dans le `State` du widget ; tout ce qui est partagé ou persisté (dépenses, budget, filtres, session) est dans un provider.
- **`ChatProvider`** : gère aussi ses états de chargement (`isLoading` → bulle d'attente) et d'erreur (`errorMessage` si le backend ne répond pas).

---

## 6. Questions probables du jury

- **« Où est l'IA ? »** → La catégorisation est un moteur de règles local par mots-clés (le plus long mot-clé reconnu gagne, accents ignorés), affiché comme simulation locale ; aucun modèle n'est embarqué dans l'app. L'assistant conversationnel (bonus) interroge un backend FastAPI qui fait un RAG sur une base d'articles de conseils ; seuls les agrégats du mois lui sont envoyés.
- **« Pourquoi le total des catégories est-il égal au total général ? »** → Les deux sont calculés à partir de la même liste `inMonth` ; une dépense sans catégorie est classée « Non classée » ; les pourcentages entiers sont répartis au plus fort reste pour totaliser exactement 100 %.
- **« Comment deux utilisateurs sont-ils séparés ? »** → `user_id` dans chaque requête SQL, rechargement au login, `clear()` au logout ; testé.
- **« Pourquoi pas de navigateur imbriqué / go_router ? »** → 4 onglets + 2 pages poussées : `IndexedStack` + `Navigator.push` suffisent et préservent l'état des onglets sans configuration.
- **« Pourquoi Provider plutôt que Riverpod / Bloc ? »** → une seule dépendance, état lisible, méthode `notifyListeners` simple à expliquer, tests unitaires directs.
- **« Que se passe-t-il si je supprime une dépense ? »** → `Dismissible` → `deleteExpense(id)` → `notifyListeners()` → liste, total, dashboard et stats recalculés ; suppression SQLite en arrière-plan.
- **« Les données quittent-elles le téléphone ? »** → Non, tout est en SQLite local ; seule exception : l'assistant (agrégats du mois uniquement).

---

## 7. Checklist avant la soutenance

- [ ] `flutter pub get` puis `flutter test` (8 fichiers dans `test/`) : tout passe.
- [ ] Lancer l'app sur un appareil/émulateur ; créer le compte de démo, définir le budget du mois, saisir 2–3 dépenses.
- [ ] Vérifier que la session est bien mémorisée (relancer l'app → dashboard direct).
- [ ] Répéter le scénario chronométré au moins une fois ; prévoir le budget pour déclencher (ou non) l'alerte de dépassement.
- [ ] Backend assistant : uniquement s'il est lancé à côté (`uvicorn`, clé dans `backend/.env`) ; sinon l'annoncer comme bonus hors démo.
- [ ] Le `README.md` dit encore « L'onglet Stats est en préparation » et ne mentionne pas l'assistant : le mettre à jour avant de le partager.
