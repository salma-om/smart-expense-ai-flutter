# Statistiques — spécification technique

Complète `statistiques-produit.md`. Ce document décrit *comment* c'est codé.

## 1. Règles de travail

- Lire d'abord le code existant (`lib/models`, `lib/screens`, `lib/data`, accès SQLite, navigation, gestion d'état) avant d'écrire quoi que ce soit.
- Suivre l'architecture et la gestion d'état déjà en place (Provider ou `setState`). Ne pas en introduire une nouvelle.
- Ne pas modifier les écrans des autres membres. Seule modification tolérée hors de mes fichiers : brancher mon écran dans la navigation existante, au minimum.
- Ne pas changer le schéma SQLite. Si une lecture manque, ajouter une méthode **en lecture seule** dans le repository existant et le signaler.
- Ne jamais commiter `GeneratedPluginRegistrant.*` ni `pubspec.lock`. Utiliser `git add lib/ test/ docs/`, jamais `git add .`.

## 2. Fichiers (adapter aux dossiers existants)

| Fichier | Rôle |
|---------|------|
| `lib/models/stats_models.dart` | `StatsPeriod`, `CategoryTotal`, `CategoryDelta`, `PeriodComparison` |
| `lib/services/stats_calculator.dart` | Fonctions **pures** : aucun import Flutter ni SQLite |
| `lib/screens/statistics_screen.dart` | Écran, état et branchement aux données |
| `lib/widgets/stats/` | `period_selector`, `category_total_tile`, `comparison_card`, `budget_gauge`, (bonus) `category_donut` |
| `test/stats_calculator_test.dart` | Tests unitaires de la logique |

## 3. Modèles (esquisse)

```dart
class StatsPeriod { final int year; final int month; /* start, endExclusive */ }
class CategoryTotal { final String category; final double totalMad; final double share; }
class CategoryDelta { final String category; final double a; final double b; final double deltaMad; final double? deltaPct; }
class PeriodComparison { final double totalA; final double totalB; final double deltaMad; final double? deltaPct; final List<CategoryDelta> byCategory; }
```

## 4. API de la logique

```dart
List<Expense> filterByPeriod(List<Expense> all, StatsPeriod p);
double totalOf(List<Expense> expenses);
List<CategoryTotal> totalsByCategory(List<Expense> expenses);
PeriodComparison comparePeriods(List<Expense> all, StatsPeriod a, StatsPeriod b);
```

Réutiliser le modèle `Expense` existant. Ne pas le redéfinir.

## 5. Règles de calcul

- Une période = un mois calendaire : du 1er à 00:00 inclus au 1er du mois suivant à 00:00 **exclu**.
- Montants en `double` MAD. Pour comparer des totaux, passer en centimes (`(x * 100).round()`) ou utiliser une tolérance de 0,005.
- `deltaMad = b - a`. `deltaPct = a == 0 ? null : (b - a) / a * 100`.
- Catégories présentes d'un seul côté : l'autre côté vaut 0.
- Tri : total décroissant, puis nom alphabétique à égalité.
- Dépense sans catégorie : « Autres » (à confirmer dans le code existant).
- Filtrer par utilisateur connecté **avant** tout calcul.

## 6. Gestion d'état et données

- Charger les dépenses de l'utilisateur via la couche de données existante, puis calculer avec les fonctions pures.
- Recalculer quand : la période change, une dépense est ajoutée, modifiée ou supprimée (au retour sur l'écran ou via l'état partagé).
- Prévoir les trois états : chargement, vide, données.

## 7. Dépendances

- Aucune pour le MVP, hors `intl` pour le formatage si déjà présent.
- `fl_chart` uniquement à l'étape bonus graphique. Fixer une version compatible avec le SDK Flutter du projet.

## 8. Tests unitaires (obligatoires)

1. Total par catégories = total général (plusieurs jeux de données).
2. Ajouter une dépense modifie les totaux.
3. Période vide : totaux à 0, aucune exception.
4. Frontières de mois : une dépense au 1er du mois suivant à 00:00 n'est pas comptée.
5. Comparaison : catégorie présente d'un seul côté.
6. Comparaison : référence à 0, donc `deltaPct == null`.
7. Tri stable (égalité de totaux).
8. Dépenses d'un autre utilisateur exclues (si le filtre est dans la logique testable).

## 9. Étapes d'implémentation (un commit chacune)

1. **Plan** : lecture du code, plan écrit, validation avant d'écrire du code.
2. **Logique + tests** : modèles, calculateur, tests verts.
3. **Écran MVP** : sélecteur de période, total, liste par catégorie, comparaison, états vides, branchement navigation.
4. **Bonus UI** : B1, B2, B3, B4, B7.
5. **Bonus graphiques** : B5 avec `fl_chart`.
6. **Observations** : B6 (règles locales, étiquette « simulation locale »).
7. **Finition** : `flutter analyze`, `flutter test`, test manuel du scénario complet.

## 10. Qualité

- `flutter analyze` : zéro erreur.
- `flutter test` : tout vert.
- Pas de `print` oublié, pas de code mort, noms clairs, fichiers courts.
- Chaque widget reçoit ses données en paramètres (testable, réutilisable).
