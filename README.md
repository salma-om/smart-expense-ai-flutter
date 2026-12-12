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

L’onglet **Stats** est en préparation.

## Lancer

```bash
flutter pub get
flutter run
```



## Base de données

`smart_expense.db` — tables `users`, `expenses`, `budgets`, `user_session`.
Chaque compte ne voit que ses propres données.
Les budgets sont conservés après la fermeture de l’application. Les règles
personnalisées sont réinitialisées à la déconnexion ou au redémarrage.


## Tests

```bash
flutter test
```
