# SmartExpense AI

**Mini-projet 07 — ENIAD Berkane**  
**Filière :** IA  
**Année universitaire :** 2026–2027  
**Encadrant :** Pr. Mohamed Boudchiche

## Présentation

SmartExpense AI est une application mobile multiplateforme développée avec Flutter pour suivre les dépenses personnelles d’un étudiant, en dirhams marocains (MAD).

L’application fonctionne sans aucune donnée fictive : les dépenses et budgets sont saisis par l’utilisateur et gardés uniquement en mémoire. Elle ne demande ni ne stocke de véritable identifiant bancaire ou de donnée financière sensible.

## Écrans

1. **Tableau de bord** — Affiche le budget du mois, le total dépensé, le reste estimé et les catégories principales. Des alertes visuelles signalent un dépassement du budget.
2. **Mes dépenses** — Présente une liste filtrable par date et par catégorie, avec une recherche par description et un tri chronologique.
3. **Ajouter / modifier** — Formulaire comprenant une description obligatoire, un montant positif en MAD, une date et une catégorie proposée.
4. **Statistiques** — Affiche les totaux par catégorie et une comparaison simple entre deux périodes.
5. **Paramètres** — Permet de définir le budget mensuel et de gérer le dictionnaire de catégories.

## Simulation locale de suggestion de catégorie

Aucun modèle de classification n’est entraîné. La suggestion est réalisée localement à partir de règles de mots-clés, par exemple :

- « taxi » ou « bus » → Transport
- « restaurant » → Alimentation
- « livre » → Études

L’application affiche explicitement la règle utilisée ainsi que la mention **« simulation locale »** ou **« résultat illustratif »**. L’étudiant peut corriger manuellement la catégorie suggérée. Sa correction prime toujours sur la suggestion, par exemple : « Bus vers ENIAD » corrigé en « Études ».

## Architecture technique

### Modèles Dart

- `Expense(id, description, amountMad, date, category)`
- `Budget(month, limitMad)`
- `CategoryRule(keyword, category)`

### Organisation des dossiers

- `lib/models/` — Modèles de données
- `lib/providers/` — Source unique de vérité (ExpenseProvider)
- `lib/screens/` — Écrans de l’application
- `lib/widgets/` — Widgets réutilisables
- `lib/utils/` — Aides de calcul et de formatage
- `lib/theme/` — Thème et couleurs (Material 3)
- `lib/main.dart` — Point d’entrée de l’application

### Gestion d’état

La gestion d’état repose sur `StatefulWidget` et `setState`, ou sur Provider.

## Installation et lancement

Prérequis : Flutter installé et configuré, ainsi qu’un téléphone Android connecté ou un émulateur Android.

```bash
git clone <URL_DU_DEPOT>
cd <DOSSIER_DU_PROJET>
flutter pub get
flutter run
```

## Captures d’écran

- **Liste des dépenses** : à ajouter
- **Formulaire et interaction** : à ajouter
- **Résultat simulé** : à ajouter

## Répartition du travail

À compléter par les membres de l’équipe.

| Membre | Widgets | Navigation | Gestion d’état |
|---|---|---|---|
|  |  |  |  |
|  |  |  |  |
|  |  |  |  |
