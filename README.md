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

Les onglets **Stats** et **Paramètres** sont des pages vides, en préparation.

## Lancer

```bash
flutter pub get
flutter run
```

Android, iOS ou macOS uniquement : la base utilise `sqflite` natif (pas de
Chrome ni de Windows).

## Base de données

`smart_expense.db` — tables `users`, `expenses`, `budgets`, `user_session`.
Chaque compte ne voit que ses propres données.

Sur Android :
`/data/data/com.example.smart_expense_ai/databases/smart_expense.db`

## Tests

```bash
flutter test
```
