# Chatbot local : décisions produit

Projet : SmartExpense AI (ENIAD Berkane, mini-projet 07).
Statut : **amélioration facultative**, hors MVP. Le MVP (CRUD, catégorisation, totaux, filtres, alertes budget) ne doit pas changer de comportement.
Ce document décrit **ce que fait le chatbot**. La façon de le construire est dans `chatbot_implementation.md`.

## 1. Principes

| # | Principe |
|---|----------|
| P1 | **Aucun vrai modèle d'IA.** Le chatbot applique des règles locales (mots-clés, calculs). Rien n'est envoyé sur Internet. |
| P2 | Chaque réponse du chatbot porte l'étiquette **« simulation locale »**. La proposition de répartition porte en plus **« résultat illustratif »**. |
| P3 | **Lecture seule par défaut.** Le chatbot lit les dépenses et les budgets. Il n'écrit qu'à un seul moment : quand l'utilisateur confirme une répartition de budget (fonction B). |
| P4 | Les chiffres du chatbot sont **les mêmes que ceux de l'écran Statistiques** : ils sortent des mêmes fonctions de calcul. |
| P5 | Le chatbot ne lit que les dépenses du **compte connecté**. Données de démonstration uniquement, jamais de vraies données bancaires. |
| P6 | Français d'abord. Le dictionnaire est rangé pour pouvoir ajouter l'arabe et la darija plus tard sans réécrire la logique. |

## 2. Fonctions

### Fonction A : questions sur les dépenses (lecture seule)

L'utilisateur pose une question en texte libre dans l'onglet **Assistant**. Le chatbot :

1. **nettoie** le message (minuscules, sans accents ni ponctuation) ;
2. **détecte l'intention** : l'intention dont le plus de mots-clés apparaissent dans le message gagne ;
3. **extrait** les informations utiles : catégorie, période, montant ;
4. **calcule** avec les fonctions de l'écran Statistiques ;
5. **répond** avec une phrase type, remplie avec les chiffres.

### Fonction B : planification du budget

L'utilisateur donne un montant (« j'ai un budget de 2000 MAD »). Le chatbot propose une répartition par catégorie avec des pourcentages par défaut, que l'utilisateur peut ajuster. **Rien n'est enregistré avant que l'utilisateur appuie sur « Valider ».** Une fois validées, les limites par catégorie permettent d'afficher des alertes de dépassement par catégorie.

## 3. Intentions

Le score d'une intention est le **nombre de ses mots-clés trouvés** dans le message nettoyé. Le score le plus élevé gagne. Si aucun mot-clé n'est trouvé (score 0), l'intention est `inconnu`.

**En cas d'égalité**, l'ordre de priorité fixe est : `planifier_budget` > `budget_restant` > `comparaison` > `categorie_dominante` > `total_categorie` > `aide`. Une demande précise passe ainsi avant une demande générale.

**Bonus d'entités** : une catégorie trouvée ajoute +1 à `total_categorie`. Un montant trouvé ajoute +1 à `planifier_budget`.

Les mots-clés sont écrits **déjà nettoyés** (sans accents). Le pluriel simple est retiré (« depenses » → « depense »), il suffit donc d'écrire le singulier.

| Intention | Mots-clés (français, v1) | Exemples de questions |
|-----------|--------------------------|-----------------------|
| `total_categorie` | combien, total, depense, depenser, somme, montant, coute, paye, payer, achat | « Combien j'ai dépensé en transport ce mois ? » · « Total alimentation en novembre » · « Mes dépenses du mois dernier » |
| `budget_restant` | reste, restant, rester, il me reste, disponible, encore, solde, depasse, depassement, budget, limite | « Combien il me reste sur mon budget ? » · « Est-ce que j'ai dépassé mon budget ? » · « Il me reste combien en loisirs ? » |
| `categorie_dominante` | le plus, plus gros, plus grosse, plus cher, dominante, principale, top, ou va mon argent | « Où je dépense le plus ? » · « Quelle est ma catégorie principale ? » |
| `comparaison` | comparer, comparaison, compare, par rapport, evolution, augmente, augmentation, baisse, diminue, difference, hausse (les mots de période comme « mois dernier » ne comptent pas ici : sinon « mes dépenses du mois dernier » serait pris pour une comparaison) | « Compare ce mois avec le mois dernier » · « Mes dépenses ont augmenté ? » · « Évolution du transport par rapport au mois précédent » |
| `planifier_budget` | planifier, plan, repartir, repartition, organiser, j ai un budget, budget de, propose, conseil | « J'ai un budget de 2000 MAD » · « Aide-moi à répartir 1500 dh » · « Planifier mon budget de 3000 dirhams » |
| `aide` | aide, aider, help, que peux tu faire, exemple, bonjour, salut, salam | « Aide » · « Que peux-tu faire ? » · « Bonjour » |
| `inconnu` | (aucun mot-clé trouvé) | « Quel temps fait-il ? » · « ??? » |

### Entités extraites

| Entité | Comment elle est reconnue | Valeur par défaut |
|--------|---------------------------|-------------------|
| **Catégorie** | 1) nom d'une catégorie de l'application (`Transport`, `Logement & charges`…), ou l'un de ses mots ; 2) un synonyme du dictionnaire du chatbot (« nourriture », « manger » → Alimentation) ; 3) un mot-clé du dictionnaire `CategoryRule` existant et des règles de la session (« taxi » → Transport). « transport » et « transports » donnent le même résultat. | Aucune : réponse sur le total général. |
| **Période** | « ce mois », « mois en cours », « mois actuel » → mois courant · « mois dernier », « mois précédent », « mois passé » → mois précédent · nom d'un mois (« en novembre ») → la dernière occurrence de ce mois (mois courant compris). | Mois courant (le mois est toujours écrit dans la réponse). |
| **Montant** | Nombre suivi ou non de `mad`, `dh`, `dhs`, `dirham(s)`. « 2000 », « 2 000 » et « 2000,50 » sont acceptés. Une virgule ou un point suivi de 1 ou 2 chiffres marque les décimales. Un point suivi de 3 chiffres sépare les milliers. | Aucun. |

## 4. Réponses types

Les montants s'affichent comme dans le reste de l'application : `1 250,00 MAD`. Chaque bulle du chatbot porte l'étiquette **simulation locale**.

| Intention | Cas | Réponse type |
|-----------|-----|--------------|
| `total_categorie` | catégorie trouvée | « En décembre 2026, tu as dépensé **450,00 MAD** en Transport (6 dépenses, 18 % du total du mois). » |
| | sans catégorie | « En décembre 2026, tu as dépensé **2 480,00 MAD** au total (23 dépenses). » |
| | aucune dépense | « Aucune dépense en Transport en décembre 2026. » |
| `budget_restant` | budget défini, pas dépassé | « Budget de décembre 2026 : 2 000,00 MAD. Dépensé : 1 450,00 MAD. **Il te reste 550,00 MAD**, soit environ 45,83 MAD par jour pendant les 12 jours restants. » |
| | budget dépassé | « ⚠ Budget de décembre 2026 **dépassé de 120,00 MAD** (2 120,00 MAD dépensés pour 2 000,00 MAD prévus). » |
| | aucun budget | « Aucun budget n'est défini pour décembre 2026. Définis-en un dans Paramètres, ou écris par exemple « j'ai un budget de 2000 MAD ». » |
| | catégorie avec limite (fonction B) | « Transport : 260,00 MAD dépensés sur une limite de 300,00 MAD. Il te reste 40,00 MAD. » |
| `categorie_dominante` | normal | « En décembre 2026, ta catégorie principale est **Alimentation** : 620,00 MAD (43 % du total). » |
| | aucune dépense | « Aucune dépense en décembre 2026, il n'y a donc pas de catégorie principale. » |
| `comparaison` | normal | « Décembre 2026 : 1 450,00 MAD. Novembre 2026 : 1 200,00 MAD. Écart : **+250,00 MAD (+21 %)**. Plus forte hausse : Transport (+120,00 MAD). » |
| | mois de référence vide | « Décembre 2026 : 1 450,00 MAD. Aucune dépense en novembre 2026 (nouveau). » |
| | avec catégorie | « Transport : 300,00 MAD en décembre 2026 contre 180,00 MAD en novembre 2026 (+120,00 MAD, +67 %). » |
| `aide` | toujours | « Je suis un assistant local (sans IA réelle). Je peux te donner le total d'une catégorie, ton budget restant, ta catégorie principale, comparer deux mois, ou t'aider à répartir un budget. » + 3 exemples cliquables. |
| `inconnu` | toujours | « Je n'ai pas compris ta question. Essaie par exemple : » + 3 exemples cliquables (voir ci-dessous). |
| `planifier_budget` | montant valide | Carte de proposition (section 5), étiquette **« simulation locale · résultat illustratif »**. |
| | montant absent | « Quel budget veux-tu répartir ? Écris par exemple « j'ai un budget de 2000 MAD ». » |
| | montant ≤ 0 | « Le budget doit être un montant positif, par exemple 2000 MAD. » |

**Les 3 exemples cliquables** (aide et inconnu) : toucher un exemple l'envoie comme message.

1. « Combien j'ai dépensé en transport ce mois ? »
2. « Combien il me reste sur mon budget ? »
3. « J'ai un budget de 2000 MAD, aide-moi à le répartir »

## 5. Fonction B : planification du budget

### Répartition par défaut

| Ligne du plan | Catégorie de l'application | Part par défaut |
|---------------|----------------------------|-----------------|
| Alimentation | `Alimentation` | 35 % |
| Transport | `Transport` | 15 % |
| Études | `Études` | 15 % |
| Logement & charges | `Logement & charges` | 15 % |
| Loisirs | `Loisirs & sorties` | 10 % |
| Épargne & imprévus | aucune (réserve) | 10 % |
| **Total** | | **100 %** |

Exemple pour 2000 MAD : 700 · 300 · 300 · 300 · 200 · 200 MAD.

### Déroulement

1. L'utilisateur écrit « j'ai un budget de 2000 MAD ».
2. Le chatbot affiche une **carte de proposition** : une ligne par poste (part en % et montant en MAD), des boutons **−5 % / +5 %** pour ajuster, le total en %, et deux boutons : **Valider** et **Annuler**.
3. **Valider** n'est actif que si le total vaut exactement 100 %. Sinon la carte affiche par exemple « Total : 95 % (il manque 5 %) ».
4. La carte dit clairement ce qui sera enregistré : les limites par catégorie du mois, et ce qui sera **remplacé** si des limites existent déjà.
5. **Valider** → les limites sont enregistrées, puis le chatbot répond « Répartition appliquée pour décembre 2026. » **Annuler** → rien n'est enregistré, puis le chatbot répond « Répartition annulée, aucun réglage modifié. »
6. Écrire « oui », « valider » ou « confirmer » pendant qu'une proposition attend a le même effet que le bouton Valider. « non » ou « annuler » ont le même effet que Annuler.

### Règles

- Le montant de chaque ligne est calculé au centime près. La **somme des lignes est toujours égale au budget donné**. L'écart d'arrondi est corrigé sur une ligne, selon une règle fixe (voir le document d'implémentation).
- Le budget doit être **> 0** et **≤ 100 000 MAD** (voir Q8).
- Le chatbot **n'écrase jamais un réglage sans accord** : sans Valider, rien ne change.
- Une limite dépassée dans une catégorie déclenche une **alerte visuelle par catégorie** (voir Q6 pour l'endroit).

## 6. Cas limites

| Cas | Comportement attendu |
|-----|----------------------|
| Message vide ou seulement des espaces | Bouton d'envoi désactivé, aucun message envoyé. |
| Message très long | Saisie limitée à 300 caractères. |
| Seulement des émojis ou de la ponctuation | `inconnu` : message d'aide, pas d'erreur. |
| Aucune dépense enregistrée | Chaque intention a sa phrase « aucune dépense » (section 4). |
| Dépense sans catégorie | Comptée dans « Non classée », comme dans Statistiques. |
| Plusieurs catégories (« transport et alimentation ») | Une ligne par catégorie trouvée, 3 au maximum. |
| Mois nommé dans le futur (« en mars » en décembre) | On prend le dernier mois de mars écoulé (mars de l'année en cours ou de l'année précédente). |
| Mois précédent vide (comparaison) | Pas de pourcentage, mention « nouveau ». |
| Budget nul, négatif ou non numérique | Refusé, avec un message clair. Aucune proposition. |
| Budget trop grand (> 100 000 MAD) | Refusé : « Montant trop élevé pour un budget étudiant mensuel (100 000 MAD maximum). » |
| Plusieurs montants (« 2000 ou 3000 ») | « Donne un seul montant, s'il te plaît. » |
| « oui » sans proposition en attente | « Il n'y a rien à confirmer pour le moment. » |
| Nouvelle proposition alors qu'une autre attend | La nouvelle remplace l'ancienne. L'ancienne carte passe en lecture seule (« remplacée »). |
| Autre question pendant une proposition | Le chatbot répond. La proposition reste en attente avec ses boutons. |
| Négation (« je n'ai rien dépensé ») | Non gérée en v1 : la limite est notée dans le README. |
| Déconnexion | L'historique du chat est effacé (rien n'est gardé entre deux comptes). |

## 7. Questions ouvertes (avec réponse recommandée)

> **Validé le 19/12/2026** : toutes les réponses recommandées sont retenues. L'équipe autorise les **ajouts** dans les fichiers partagés (sans supprimer le travail existant). Q6 est élargie : les alertes par catégorie apparaissent aussi sur le tableau de bord.

1. **Où placer l'onglet « Assistant » ?** La barre du bas a 5 places (4 onglets et le bouton « Ajouter » au centre). Le fichier `main_shell.dart` est partagé avec l'équipe.
   **Recommandé :** un 6ᵉ élément, `Accueil · Dépenses · [+] · Stats · Assistant · Paramètres`. Le bouton « + » ne sera plus parfaitement centré. Vérification de la mise en page sur un écran de 360 px. Accord de l'équipe nécessaire avant de modifier `main_shell.dart`.

2. **Les limites par catégorie doivent-elles survivre au redémarrage de l'application ?**
   **Recommandé :** oui, dans une nouvelle table SQLite `category_budgets`, comme les budgets mensuels. Pour cela il faut passer la base en version 2. La migration **ajoute** la table sans toucher aux tables existantes. `database_helper.dart` appartient à une coéquipière : accord nécessaire.
   *Autre option :* garder les limites en mémoire pour la session seulement. C'est plus simple, mais tout est perdu à la déconnexion.

3. **Où garder les limites en mémoire dans l'application ?**
   **Recommandé :** dans `ExpenseProvider`, avec quelques méthodes **ajoutées** sur le modèle du budget mensuel. Ainsi elles sont chargées à la connexion et effacées à la déconnexion, comme les autres données, sans risque de fuite entre comptes. Aucune méthode existante n'est modifiée. Fichier partagé : accord nécessaire.

4. **« Épargne & imprévus » : faut-il l'enregistrer comme une limite de catégorie ?**
   **Recommandé :** non. Ce n'est pas une catégorie de dépense (aucune dépense n'y est classée). C'est une **réserve** = budget − somme des limites. Les catégories sans limite (Santé, Téléphone…) puisent dans cette réserve.

5. **Que faire du budget mensuel existant quand on valide une répartition ?**
   **Recommandé :** s'il n'existe pas, il est fixé au montant donné, et la carte l'annonce. S'il existe et diffère, la carte affiche une case « Mettre aussi le budget du mois à 2 000 MAD », **décochée par défaut**. Le budget mensuel n'est jamais modifié sans que l'utilisateur coche cette case.

6. **Où afficher les alertes de dépassement par catégorie ?**
   **Décidé :** partout où l'utilisateur regarde son budget, sans rien retirer de l'existant :
   - **Tableau de bord** : un bandeau « Limites dépassées » sous l'alerte du budget mensuel, et un repère « limite » dans la liste des catégories du mois.
   - **Statistiques** : un badge « limite dépassée » ou « x % de la limite » sur chaque catégorie qui a une limite.
   - **Chatbot** : la réponse `budget_restant` donne le reste par catégorie.

7. **Quelle période par défaut quand l'utilisateur n'en cite aucune ?**
   **Recommandé :** le mois calendaire en cours, toujours écrit dans la réponse (« En décembre 2026… »). Pas le mois choisi dans un autre écran : le chatbot serait alors imprévisible.

8. **Plafond du budget à planifier ?**
   **Recommandé :** 100 000 MAD. Au-delà, le montant est sans doute une erreur de saisie pour un budget étudiant mensuel.

9. **Pour quel mois appliquer la répartition ?**
   **Recommandé :** le mois en cours, ou le mois cité (« pour janvier », dans ce cas le prochain janvier). Le mois est écrit sur la carte avant validation.

10. **Comment ajuster les pourcentages ?**
    **Recommandé :** boutons −5 % / +5 % sur la carte (pas de saisie par texte en v1, plus simple et sans ambiguïté).

11. **Faut-il garder l'historique de la conversation ?**
    **Recommandé :** non. Il reste en mémoire tant que l'application est ouverte, et il est effacé à la déconnexion.

12. **Le chatbot utilise-t-il aussi les règles personnalisées de l'écran Paramètres ?**
    **Recommandé :** oui, en lecture seule. Ainsi « taxi » ou un mot-clé ajouté par l'utilisateur est reconnu de la même façon que dans le formulaire d'ajout.

## 8. Critères d'acceptation

- [ ] Toutes les réponses portent « simulation locale ». La proposition porte aussi « résultat illustratif ».
- [ ] « transport » et « transports » donnent la même réponse.
- [ ] Le total donné par le chatbot est égal à celui de l'écran Statistiques pour le même mois et la même catégorie.
- [ ] Un message incompréhensible donne le message d'aide et 3 exemples cliquables, sans erreur.
- [ ] La somme des lignes d'une répartition est égale au budget donné, et les parts font 100 %.
- [ ] Un budget nul ou négatif est refusé avec un message clair.
- [ ] Aucun réglage n'est modifié tant que l'utilisateur n'a pas validé.
- [ ] Les écrans existants (Accueil, Dépenses, Ajout, Statistiques, Paramètres) fonctionnent comme avant, et tous les tests existants passent.
