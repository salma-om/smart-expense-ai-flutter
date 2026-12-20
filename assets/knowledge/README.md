# Base de connaissances de l'assistant

Les documents indexés sont les fichiers numérotés `01_...md` à `08_...md` :

| Document | Contenu |
|---|---|
| `01_presentation.md` | Présentation de SmartExpense AI, objectifs et fonctionnalités |
| `02_categories.md` | Catégories de dépenses et exemples |
| `03_budget.md` | Gestion du budget, calcul du reste et dépassement |
| `04_conseils_economie.md` | Conseils pour économiser selon les catégories |
| `05_gestion_depenses.md` | Ajouter, modifier, supprimer et rechercher une dépense |
| `06_statistiques.md` | Explication des statistiques, graphiques et comparaisons |
| `07_faq.md` | Questions fréquentes et réponses sur l'application |
| `08_regles_chatbot.md` | Règles de réponse du chatbot |

Règles à respecter quand on en modifie un :

- Une section par idée, introduite par un titre `##` explicite (50 à 200 mots).
- Chaque section doit se comprendre seule : pas de « voir ci-dessus ».
- Écrire en français avec les mots des utilisateurs et leurs synonymes.
- Pas de tableaux, pas d'images, aucune donnée personnelle, aucun montant appartenant à l'utilisateur.
- Le titre de section (`##`) est recopié au début de chaque morceau indexé.

Découpage : chaque titre `##` devient un morceau, stocké dans `backend/app/database/vectors.json`. Les anciens fichiers thématiques (alimentation.md, transport.md…) restent sur disque mais sont ignorés tant qu'un document numéroté existe ; ils peuvent être supprimés.
