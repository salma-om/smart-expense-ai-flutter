# Chatbot local : implémentation technique

Projet : SmartExpense AI (ENIAD Berkane, mini-projet 07).
Ce document décrit **comment** le chatbot est construit. Le *quoi* (intentions, réponses, cas limites) est dans `chatbot_decisions_produit.md`. Les points marqués **(Q n)** dépendent d'une question ouverte de ce document-là.

## 1. Architecture

Le chatbot est découpé en couches. Seule la couche écran connaît Flutter. Tout le reste est du **Dart pur**, testable sans téléphone et sans base de données.

```
 ChatScreen (onglet Assistant)          ← Flutter : bulles, saisie, carte de plan
     │  lit ExpenseProvider (dépenses, budgets, limites, règles)
     ▼
 ChatbotService                         ← Dart pur : le pipeline
     │ 1. nettoyer   2. intention   3. entités   4. calcul   5. phrase
     ├──► chatbot_rules.dart            ← dictionnaire (intentions, périodes, synonymes)
     ├──► expense_calculator.dart       ← façade vers stats_calculator.dart (MÊMES calculs que Statistiques)
     └──► BudgetPlannerService          ← Dart pur : propose / ajuste / valide une répartition
                │ seulement après « Valider »
                ▼
          ExpenseProvider.saveCategoryBudgets  →  SQLite (table category_budgets)
```

**Pourquoi ce découpage :**

- Le **total du chatbot est égal à celui de l'écran Statistiques** par construction : les deux appellent `stats_calculator.dart`, et aucune formule n'est recopiée.
- Le **service de planification** est construit et testé seul, avant d'être branché au chatbot.
- La seule écriture en base passe par **une seule fonction**, appelée uniquement par la confirmation. C'est facile à vérifier dans un test.

## 2. Fichiers

### À créer

| Fichier | Rôle |
|---------|------|
| `lib/data/chatbot_rules.dart` | Dictionnaire **de données** : mots-clés par intention, mots de période, noms de mois, synonymes de catégories, exemples cliquables, exceptions du pluriel. Une liste par langue (`fr` en v1). |
| `lib/models/chat_message.dart` | `ChatMessage` : un message affiché (voir §3). |
| `lib/models/category_budget.dart` | `CategoryBudget` : limite d'une catégorie pour un mois (voir §3). |
| `lib/services/expense_calculator.dart` | Façade **sans logique propre** : chaque fonction appelle `stats_calculator.dart` (`filterByPeriod`, `totalOf`, `totalsByCategory`, `comparePeriods`, `remainingBudget`, `isOverBudget`). |
| `lib/services/chatbot_service.dart` | Pipeline nettoyer → intention → entités → calcul → phrase. Garde la proposition en attente et gère confirmer / annuler. |
| `lib/services/budget_planner_service.dart` | Répartition par défaut, ajustement ±5 %, validation, conversion en `CategoryBudget`. Contient aussi les petits modèles `BudgetPlan` et `PlanLine`. |
| `lib/screens/chat_screen.dart` | Onglet « Assistant » : bandeau « simulation locale », liste de bulles, exemples cliquables, champ de saisie (300 caractères au maximum), carte de proposition. |
| `lib/widgets/chat/` | Widgets de l'écran : `chat_bubble.dart`, `suggestion_chips.dart`, `plan_card.dart`. |
| `test/expense_calculator_test.dart`, `test/chatbot_rules_test.dart`, `test/chatbot_service_test.dart`, `test/budget_planner_service_test.dart`, `test/chat_screen_test.dart` | Tests (voir §6). |

### À modifier (ajouts seulement, aucun comportement existant changé)

| Fichier | Propriétaire | Modification | Accord |
|---------|--------------|--------------|--------|
| `lib/screens/main_shell.dart` | partagé | Ajout de l'onglet « Assistant » (6ᵉ élément de la barre, et 5ᵉ écran dans l'`IndexedStack`). Les index existants sont décalés avec soin : Paramètres reste accessible depuis le tableau de bord et les Statistiques. | Validé (Q1) |
| `lib/data/database_helper.dart` | coéquipière | Base en **version 2**. `onUpgrade` crée la table `category_budgets` si l'ancienne version est < 2. `onCreate` la crée aussi pour les nouvelles installations. Trois méthodes sont ajoutées : lire, enregistrer (transaction), supprimer. Les tables existantes ne sont pas touchées. | Validé (Q2) |
| `lib/providers/expense_provider.dart` | partagé | Ajout d'une map `_categoryBudgets`, chargée dans `loadForUser` et vidée dans `clear()`, avec les méthodes `categoryBudgetsFor(monthKey)` et `saveCategoryBudgets(monthKey, budgets)`. Ces méthodes suivent le modèle de `setBudget` (on attend SQLite, puis on vérifie que la session n'a pas changé). | Validé (Q3) |
| `lib/screens/dashboard_screen.dart`, `lib/widgets/dashboard/category_item.dart` | coéquipière | Ajout d'un bandeau « Limites dépassées » et d'un repère de limite par catégorie (paramètres optionnels : sans limites, l'affichage reste identique). | Validé (Q6) |
| `lib/widgets/stats/category_totals_card.dart` | moi | Paramètre **optionnel** `limits`. Vide par défaut, l'affichage est alors identique à aujourd'hui. Sinon, un badge « limite dépassée » s'affiche. | (Q6) |
| `lib/screens/statistics_screen.dart` | moi | Passe les limites du mois à la carte des catégories. | (Q6) |
| `README.md` | partagé | Nouvelle section « Chatbot local ». | — |

**Non modifiés :** `stats_calculator.dart` (seulement appelé), `category_rules.dart` et `expense_settings.dart` (seulement lus), le formulaire, le tableau de bord, l'écran Paramètres, les fichiers des plateformes et `pubspec.yaml` (aucune nouvelle dépendance).

## 3. Modèles de données

### `ChatMessage` (`lib/models/chat_message.dart`)

| Champ | Type | Description |
|-------|------|-------------|
| `text` | `String` | Texte de la bulle. |
| `isUser` | `bool` | `true` = message de l'utilisateur (bulle à droite). |
| `time` | `DateTime` | Heure d'envoi. |
| `suggestions` | `List<String>` (vide par défaut) | Exemples cliquables sous la bulle (aide, inconnu). **Ajout proposé (Q-A).** |
| `plan` | `BudgetPlan?` (null par défaut) | Proposition affichée en carte. **Ajout proposé (Q-A).** |

### `CategoryBudget` (`lib/models/category_budget.dart`)

| Champ | Type | Description |
|-------|------|-------------|
| `month` | `String` | Clé `aaaa-MM`, même format que le reste de l'application (`ExpenseProvider.monthKeyOf`). |
| `category` | `String` | Une valeur de `kCategories`, jamais « Épargne & imprévus » (Q4). |
| `limitMad` | `double` | Limite en MAD, > 0. |

Il est **séparé** de `Budget` (budget mensuel global), qui reste inchangé.

**Table SQLite `category_budgets`** (Q2) : `id`, `user_id` (clé étrangère vers users, `ON DELETE CASCADE`), `month` INTEGER, `year` INTEGER, `category` TEXT, `limit_mad` REAL, `UNIQUE (user_id, month, year, category)`. Elle suit le même modèle que la table `budgets`.

### `BudgetPlan` et `PlanLine` (dans `budget_planner_service.dart`)

| Modèle | Champs |
|--------|--------|
| `PlanLine` | `label` (« Loisirs »), `category` (`String?`, null pour la réserve), `percent` (`int`), `amountMad` (`double`) |
| `BudgetPlan` | `month` (`String`), `totalMad` (`double`), `lines` (`List<PlanLine>`), `totalPercent` (calculé), `isValid` (= total à 100 %) |

Ces objets sont **immuables** : ajuster une ligne crée un nouveau plan. La carte affichée ne peut donc jamais être modifiée par erreur.

### Réponse du service : `ChatReply`

`text`, `intent` (enum `ChatIntent`), `suggestions`, `plan`. L'écran transforme chaque `ChatReply` en `ChatMessage`.

## 4. Détail du pipeline (`ChatbotService`)

### 4.1 Nettoyage

1. Passage en minuscules et retrait des accents avec `normalizeText` (déjà dans `category_rules.dart`, réutilisé).
2. Tout caractère qui n'est **ni une lettre ni un chiffre** devient une espace. Les lettres arabes (bloc `؀–ۿ`) sont **gardées**, pour l'extension future. Puis les espaces multiples sont réduites à une seule. Exemple : « Combien j'ai dépensé ? » devient `combien j ai depense`.
3. **Pluriel simple** : un mot de plus de 3 lettres finissant par `s` ou `x` perd cette lettre (`transports` → `transport`). Une courte liste d'exceptions (`mois`, `plus`, `bus`, `jus`, `gaz`…) est dans `chatbot_rules.dart`.
4. **La même fonction de nettoyage est appliquée aux mots-clés du dictionnaire.** Message et mots-clés sont donc toujours comparés sous la même forme.

### 4.2 Intention

Pour chaque intention, on compte ses mots-clés présents. Un mot-clé est présent si ` <mot-clé> ` (entouré d'espaces) apparaît dans ` <message> `. Un mot-clé peut contenir plusieurs mots (`par rapport`). Ensuite on ajoute les bonus d'entités (+1 à `total_categorie` si une catégorie est trouvée, +1 à `planifier_budget` si un montant est trouvé). Le score maximal gagne, l'égalité est départagée par l'ordre de priorité, et un score de 0 donne `inconnu`.

Si une proposition attend une réponse, les mots `oui / valider / confirmer` et `non / annuler` sont testés **avant** le calcul des intentions.

### 4.3 Entités

- **Catégorie** : 1) les noms de `kCategories` et leurs mots (« logement » ou « charges » donnent `Logement & charges`) ; 2) les synonymes de `chatbot_rules.dart` ; 3) `ExpenseProvider.settings.suggestCategory(message)`, qui combine les règles de la session et le dictionnaire `categoryRules` (Q12). On garde 3 catégories au maximum, dans l'ordre d'apparition.
- **Période** : on cherche d'abord une expression de période, puis un nom de mois, sinon le mois courant. Le résultat est un `StatsPeriod` (modèle existant). Le « maintenant » est **passé en paramètre** (`now`), ce qui rend les tests indépendants de la date du jour.
- **Montant** : une expression régulière sur le texte d'origine (avant le retrait de la ponctuation, pour garder la virgule décimale et le signe moins). Les règles sont celles du document produit, §3.

### 4.4 Calcul (`expense_calculator.dart`)

| Fonction de la façade | Appelle |
|-----------------------|---------|
| total d'un mois | `totalOf(filterByPeriod(all, période))` |
| total d'une catégorie | `totalsByCategory(filterByPeriod(…))` → la ligne de la catégorie, sinon 0 |
| catégorie dominante | première ligne de `totalsByCategory` |
| comparaison avec le mois précédent | `comparePeriods(all, période.previous, période)` |
| budget restant | `remainingBudget(dépensé, budget)` et `isOverBudget` |
| état d'une limite de catégorie | `remainingBudget` et `isOverBudget` sur le total de la catégorie |

Les calculs se font **en centimes**, déjà dans `stats_calculator`, donc sans erreur d'arrondi. Le budget mensuel vient de `ExpenseProvider.budgetFor(monthKey)`, exactement comme la jauge des Statistiques.

### 4.5 Phrase

Des modèles de phrases avec des trous, remplis avec le format MAD déjà utilisé dans l'application. Le texte des réponses est dans `chatbot_service.dart`. Seuls les **mots à reconnaître** vont dans `chatbot_rules.dart`.

## 5. Service de planification (`BudgetPlannerService`)

Il est **pur**, sans Flutter ni SQLite, et testable seul.

| Opération | Comportement |
|-----------|--------------|
| `propose(budget, mois)` | Refuse si budget ≤ 0, si ce n'est pas un nombre, ou s'il dépasse 100 000 MAD : renvoie un **message d'erreur**, sans exception. Sinon renvoie un plan avec les parts par défaut. |
| `adjust(plan, ligne, ±5)` | Nouveau plan avec la part bornée entre 0 et 100. Les montants sont recalculés. Le total peut ne plus faire 100 %, et `isValid` passe alors à `false`. |
| `toCategoryBudgets(plan)` | Refuse un plan invalide. Sinon donne une liste de `CategoryBudget`, **sans** la ligne de réserve et sans les lignes à 0 %. |

**Calcul exact des montants :** on travaille en centimes. Chaque ligne vaut `budget_centimes × part ÷ 100`, arrondi vers le bas. Le reste (quelques centimes au maximum) est ajouté à la ligne **Épargne & imprévus**, ou à la plus grosse ligne si la réserve est à 0 %. Ainsi la somme des lignes est **toujours exactement égale** au budget.

**Confirmation :** `ChatbotService` garde le plan en attente. L'écriture se fait **uniquement** dans `confirm()`, qui appelle une fonction d'application injectée (`ExpenseProvider.saveCategoryBudgets`, plus `setBudget` si la case de Q5 est cochée). `cancel()` oublie le plan sans rien écrire. Dans les tests, cette fonction est remplacée par un faux qui compte les appels.

## 6. Tests

Commande : `flutter test`. Tous les tests existants doivent rester verts.

| Fichier | Cas testés |
|---------|------------|
| `chatbot_rules_test.dart` | Nettoyage : accents, ponctuation, apostrophes, espaces multiples. `transports` → `transport`. `mois` reste `mois`. Les lettres arabes sont conservées. |
| `expense_calculator_test.dart` | Chaque fonction de la façade donne le même résultat que l'appel direct à `stats_calculator`. Mois vide → 0 sans erreur. |
| `chatbot_service_test.dart` | **[Obligatoire]** Message inconnu (« ??? », « quel temps fait-il ») → intention `inconnu`, message d'aide et 3 suggestions, sans exception. **[Obligatoire]** « transport » et « transports » donnent la même réponse. **[Obligatoire]** Le total du chatbot est égal à `totalOf` / `totalsByCategory` pour le même mois. Détection de chaque intention à partir des exemples du document produit. Égalités départagées par la priorité. Périodes : ce mois, mois dernier, mois nommé, passage d'année (janvier → décembre). Montants : `2000`, `2 000`, `2000,50`, `-500`, `0`, deux montants. |
| `budget_planner_service_test.dart` | **[Obligatoire]** Somme des lignes = budget et parts = 100 %, pour 2000, 1999,99, 1 et 100 000 MAD. **[Obligatoire]** Budget 0 et négatif refusés avec un message clair. Budget > 100 000 refusé. Ajustement ±5 % borné. Plan à 95 % → invalide et `toCategoryBudgets` refusé. La réserve n'est jamais convertie en `CategoryBudget`. |
| `chatbot_service_test.dart` (confirmation) | **[Obligatoire]** Après une proposition, la fonction d'application a été appelée 0 fois. Après `cancel()`, toujours 0. Après `confirm()`, 1 fois avec les bonnes limites. « oui » sans proposition → « rien à confirmer », 0 appel. |
| `chat_screen_test.dart` (widget) | Envoyer un message affiche les deux bulles. « simulation locale » est visible. Toucher un exemple l'envoie. Bouton d'envoi désactivé si le champ est vide. Carte de plan : Valider désactivé à 95 %, Valider appelle l'enregistrement, Annuler n'écrit rien. **[Obligatoire]** Le montant affiché par l'écran Statistiques et celui du chatbot (même mois, mêmes dépenses de démonstration) sont le même texte. |

Les tests utilisent des **dépenses de démonstration** créées dans le test, et un `ExpenseProvider` sans base de données (constructeur sans `database`, déjà utilisé par les tests existants).

## 7. Ordre de développement et commits

Un commit par étape. Avant chaque commit : `flutter analyze` et `flutter test` sans erreur. Les fichiers sont ajoutés avec `git add` en nommant chaque chemin. Jamais les fichiers des plateformes ni les lignes de `pubspec.lock` liées au SDK local.

| # | Étape | Commit |
|---|-------|--------|
| 0 | Ces deux documents, après validation | `docs(chatbot): décisions produit et plan d'implémentation` |
| 1 | `expense_calculator.dart` et ses tests | `feat(chatbot): calculs partagés avec Statistiques` |
| 2 | `chatbot_rules.dart`, nettoyage du texte, tests | `feat(chatbot): dictionnaire des intentions et nettoyage du texte` |
| 3 | `chat_message.dart` et `chatbot_service.dart` (fonction A), tests | `feat(chatbot): réponses aux questions sur les dépenses` |
| 4 | `chat_screen.dart`, widgets, onglet dans `main_shell.dart`, test widget | `feat(chatbot): onglet Assistant` |
| 5 | `category_budget.dart` et `budget_planner_service.dart` seuls, tests | `feat(budget): service de planification par catégorie` |
| 6 | Table SQLite v2 et méthodes du provider | `feat(budget): enregistrement des limites par catégorie` |
| 7 | Intention `planifier_budget`, carte, confirmation, tests | `feat(chatbot): planification du budget avec confirmation` |
| 8 | Alertes par catégorie : Statistiques et tableau de bord | `feat(budget): alertes de dépassement par catégorie` |
| 9 | README, section « Chatbot local » | `docs: README chatbot local` |

La fonction A est **utilisable dès l'étape 4**. Si le temps manque, les étapes 5 à 8 peuvent être livrées plus tard sans rien casser.

## 8. Extension arabe et darija

- `chatbot_rules.dart` range les mots-clés **par langue** : un ajout ne touche pas la logique.
- Le nettoyage garde déjà les lettres arabes. Pour l'arabe, il faudra ajouter : retrait des voyelles courtes (tashkil), unification de `أ إ آ` en `ا`, de `ة` en `ه` et de `ى` en `ي`.
- Exemples de darija en lettres latines à ajouter : `chhal` (combien), `bqa li` (il me reste), `had chhar` (ce mois), `chhar li fat` (le mois dernier).
- Le dictionnaire `categoryRules` contient déjà quelques mots darija (`hanout`, `khobz`).

## 9. Question technique ouverte

**Q-A. Ajouter `suggestions` et `plan` à `ChatMessage` ?** Le cahier demande `text, isUser, time`.
**Validé :** oui, comme champs **optionnels** avec une valeur par défaut. `ChatMessage(text:, isUser:, time:)` reste valide tel quel. Sinon, il faudrait une deuxième liste parallèle pour les exemples et les cartes, ce qui serait plus fragile.
