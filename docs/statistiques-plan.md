# Statistiques — plan d'implémentation

Complète `statistiques-produit.md` et `statistiques-technique.md`. Plan validé le 2026-12-14.

## Existant réutilisé

- État : Provider, un seul `ExpenseProvider` (dépenses et budgets de l'utilisateur connecté), lu avec `context.watch`.
- Données : `DatabaseHelper` filtre toutes les lectures par `user_id`. La mémoire est vidée à la déconnexion.
- Navigation : `MainShell`, `IndexedStack` à 4 onglets. L'onglet 2 est `_EmptyTab('Statistiques')`.
- Utilitaires : `DashboardHelpers.formatMad`, `monthLabel`, `previousMonthKey`, `categoryColor`, `categoryIcon`. Widget `MonthSelector`.
- Modèle : `CategoryTotal` (`amountMad`, `share`, `percent`).

## Décisions (écarts entre la spec et le code)

| # | Décision |
|---|----------|
| E1 | Une dépense sans catégorie va dans **« Non classée »**, comme dans le code existant (« Autres » est une catégorie que l'on peut choisir). |
| E2 | On réutilise le `CategoryTotal` existant. `stats_models.dart` ne contient que `StatsPeriod`, `CategoryDelta` et `PeriodComparison`. |
| E3 | `stats_calculator.dart` est pur (pas d'import Flutter ni SQLite) et a sa propre normalisation de catégorie. Un test vérifie qu'il donne le même résultat que `ExpenseProvider.byCategory`. |
| E4 | Tri par total décroissant, puis par nom à égalité. `byCategory` (dashboard) ne départage pas les égalités : on le signale à son auteur, sans le modifier. |
| E5 | `Expense` n'a pas de `userId` : l'isolation par compte est faite par la couche de données. On la teste au niveau du provider. |
| E6 | Il n'y a pas d'état de chargement : `AuthProvider` ne passe en `signedIn` qu'une fois les données chargées. On gère les états « vide » et « données ». |
| E7 | La mise à jour après ajout, modification ou suppression est automatique grâce à `context.watch`. |
| E8 | Le budget est lu avec `provider.budgetFor` et `hasBudget`. Le lien vers Paramètres passe par un callback `onOpenSettings`. |
| E9 | On réutilise `MonthSelector` pour choisir les périodes A et B. |
| E10 | Pas d'`intl` : on utilise `formatMad`. |
| E11 | Une période va du 1er à 00:00 inclus au 1er du mois suivant à 00:00 exclu. Cela couvre les dates avec ou sans heure. |
| E12 | Graphiques avec `fl_chart` ^1.3.2 (décision du 2026-12-14). Pas de second graphique 6 mois global (déjà dans le tableau de bord) : anneau de répartition + évolution d'une catégorie choisie. |
| — | `test/widget_test.dart` échouait déjà (il cherchait « en préparation »). Il est corrigé à l'étape 3, avec l'accord de l'équipe. |

## Étapes (un commit chacune)

1. Plan (ce document).
2. Logique et tests : `stats_models.dart`, `stats_calculator.dart`, `test/stats_calculator_test.dart`.
3. Écran MVP : `statistics_screen.dart`, `widgets/stats/`, branchement dans `MainShell`, correction de `widget_test.dart`.
4. Bonus d'interface : B1, B2, B3, B4, B7.
5. Graphiques : B5.
6. Observations : B6, étiquetées « simulation locale ».
7. Finition : `flutter analyze`, `flutter test`, test manuel avec deux comptes.
