# Statistiques — spécification produit

Projet : SmartExpense AI (ENIAD, mini-projet 07).
Légende : **[Cahier]** = vient du PDF du professeur. **[Bonus]** = ajout autorisé, hors cahier des charges.
Ce document décrit *ce que l'écran montre et fait*. Le *comment* est dans `statistiques-technique.md`.

## 1. Ce que demande le cahier des charges

- **[Cahier]** Écran Statistiques : « Totaux par catégorie et comparaison simple de deux périodes ».
- **[Cahier]** Calcul des sommes par catégorie et du budget restant.
- **[Cahier]** Alertes visuelles quand les dépenses dépassent le budget fixé.
- **[Cahier]** Test de validation : le total par catégories correspond au total général.
- **[Cahier]** Tout résultat non issu d'un vrai modèle IA doit afficher « simulation locale » ou « résultat illustratif ».
- **[Cahier]** Pas de maquette : filtres, boutons et calculs doivent fonctionner. Données de démonstration uniquement, jamais de vraies données bancaires.

## 2. Périmètre obligatoire (MVP)

| # | Fonction |
|---|----------|
| M1 | Sélecteur de période (mois + année). |
| M2 | Total général dépensé sur la période, en MAD. |
| M3 | Liste des catégories : total en MAD et part en %, triée du plus grand au plus petit. |
| M4 | Comparaison de deux périodes : total A, total B, écart en MAD et en %, par catégorie et au global. |
| M5 | États vides propres (aucune dépense) : message clair, pas d'erreur. |
| M6 | Cohérence : somme des catégories = total général. |
| M7 | Seules les dépenses du compte connecté sont prises en compte (comptes multi-utilisateurs). |

## 3. Bonus (par ordre de priorité)

| # | Fonction |
|---|----------|
| B1 | Barres de progression proportionnelles pour chaque catégorie. |
| B2 | Variation colorée avec flèche : une hausse de dépense en rouge, une baisse en vert. |
| B3 | Jauge « budget du mois » : dépensé / budget défini dans Paramètres, avec alerte visuelle en cas de dépassement. |
| B4 | Cartes de synthèse : catégorie dominante, plus grosse dépense de la période. |
| B5 | Graphique en anneau (répartition) et courbe d'évolution sur 6 mois. |
| B6 | « Observations » générées par règles locales (ex. « Transport a augmenté de 30 % »), avec l'étiquette **simulation locale**. |
| B7 | Toucher une catégorie affiche les dépenses qui la composent sur la période. |

## 4. Règles d'affichage

- Montants au format `1 250,00 MAD`.
- Écart positif = dépense en hausse (rouge). Écart négatif = en baisse (vert).
- Si la période de référence vaut 0 MAD, ne pas afficher de pourcentage : afficher « nouveau ».
- Les observations (B6) portent toujours l'étiquette « simulation locale ».

## 5. Questions ouvertes (avec réponse recommandée)

1. **Quelles périodes comparer ?** Recommandé : mois courant contre mois précédent par défaut, avec choix libre de deux mois.
2. **Dépense sans catégorie ?** Recommandé : la regrouper sous « Autres » (à vérifier dans le code existant, ne pas inventer de règle sans le confirmer).
3. **Quel budget pour la jauge ?** Recommandé : le budget du mois de la période A. S'il n'est pas défini, afficher « Budget non défini » avec un lien vers Paramètres.
4. **Listes ou graphiques ?** Recommandé : listes et barres d'abord (MVP), graphiques `fl_chart` en dernier.
5. **Dépassement de budget : où l'alerte ?** Recommandé : sur la jauge (B3) uniquement, pour ne pas dupliquer celle du tableau de bord.

## 6. Critères d'acceptation

- [ ] Je change de mois : les totaux changent.
- [ ] J'ajoute une dépense sur l'écran dédié : les statistiques se mettent à jour.
- [ ] La somme des catégories est égale au total général, pour toute période.
- [ ] Une période vide affiche un message, sans plantage.
- [ ] La comparaison affiche des écarts corrects, y compris avec une catégorie présente d'un seul côté.
- [ ] Un autre compte ne voit jamais mes dépenses.
- [ ] Toute observation générée est étiquetée « simulation locale ».
