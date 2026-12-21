# Comparaison des deux assistants : vue technique

Projet : SmartExpense AI (ENIAD Berkane, mini-projet 07).
Date de l'analyse : 20/12/2026. Analyse en **lecture seule** : aucune fusion, aucun push.
La vue utilisateur est dans `comparaison_produit.md`.

## 1. État Git

| Élément | Valeur |
|---------|--------|
| Ancêtre commun (`git merge-base`) | `5bd170f` feat(stats): budget restant sur la jauge |
| `statistiques` (local), absent de la branche B | 14 commits : `87898fa`, `13768c0`, `a6abe9e`, les 10 commits du chatbot et `80f6f7b` |
| `origin/feature/tableau-de-bord`, absent de `statistiques` | 2 commits : `2bf766c` « version 2 avec Chatbot RAG », `81928f2` « Version 2 avec Chatbot » |
| `origin/statistiques` | `a6abe9e` : la camarade n'y a rien poussé ; les 11 commits locaux ne sont pas poussés |
| Sauvegardes | branche `backup-statistiques` = `80f6f7b` |
| Taille du lot B | 77 fichiers, +2 552 / −295 lignes (dont un logo PNG de 1,1 Mo et 2 fichiers `.idea`) |

**Attention, commit `80f6f7b` :** il contient les lignes de `pubspec.lock` propres à votre SDK local, et un changement d'indentation dans `test/statistics_settings_test.dart`. Vos règles excluent les deux du dépôt.

## 2. Sécurité de la clé Gemini (priorité 1)

| Vérification | Résultat |
|--------------|----------|
| Motif `AIza…` (clé Google) dans **chaque commit** de `origin/feature/tableau-de-bord` | **Aucun** |
| Affectations `api_key=` / `GEMINI_API_KEY=` | Une seule : `backend/.env.example` ligne 2 (commits `2bf766c` et `81928f2`). La valeur est un **texte d'exemple** (16 caractères), pas une clé |
| Fichier `.env` versionné un jour | **Jamais** (aucun ajout ni suppression dans l'historique) |
| `.env` dans `.gitignore` | **Oui** : `.gitignore` racine lignes 41-42 (`.env`, `*.env`) et `backend/.gitignore` ligne 1 |
| Clé dans l'application Flutter | **Non** : l'app parle seulement au backend ; la clé est lue par `backend/app/config.py` depuis `backend/.env` |
| Envoi de la clé | En en-tête `x-goog-api-key`, jamais dans l'URL (`http_gemini.py`, `list_models.py`) |
| Votre dossier de travail | Aucun `.env` ni motif `AIza` (les deux `flutter_native_integration.env` sont générés par Flutter, sans secret) |

**Conclusion : aucune clé n'est exposée.** Aucune révocation n'est nécessaire d'après le dépôt. La camarade a sa clé seulement dans son `backend/.env` local, non versionné.

Deux points mineurs sont à améliorer dans B :
- `main.py` renvoie à l'application le message d'erreur brut de Gemini (300 caractères au plus) : c'est utile pour déboguer, mais trop bavard en production ;
- CORS est réglé sur `*`. C'est acceptable seulement parce que le serveur écoute sur `127.0.0.1`.

## 3. Architecture

### Version A : chatbot local à règles

| Couche | Fichiers |
|--------|----------|
| Données (dictionnaire) | `lib/data/chatbot_rules.dart` (intentions, périodes, synonymes, par langue) |
| Calcul partagé | `lib/services/expense_calculator.dart`, une façade sur `stats_calculator.dart` sans formule propre |
| Compréhension et réponse | `lib/services/chatbot_service.dart` (Dart pur, horloge injectable) |
| Budget | `lib/services/budget_planner_service.dart` (pur), `lib/models/category_budget.dart`, table SQLite `category_budgets` (version 2), méthodes ajoutées dans `ExpenseProvider` |
| Écran | `lib/screens/chat_screen.dart` (`setState`), `lib/widgets/chat/*` |
| Alertes | `lib/widgets/category_limit_badge.dart`, `category_limits_panel.dart`, paramètres optionnels sur l'accueil et dans Statistiques |

### Version B : RAG avec Gemini

| Couche | Fichiers |
|--------|----------|
| Serveur (Python, FastAPI) | `backend/app/main.py` (`/chat`, `/health`), `config.py` (lit `.env`), `models/schemas.py` (forme des totaux) |
| RAG | `document_loader.py` (découpe les `.md` par titre `##`), `embedding_service.py` (vecteurs Gemini), `vector_store.py` (`vectors.json`, cosinus), `rag_service.py`, `llm_service.py` (consignes et appel `generateContent`, température 0,2), `http_gemini.py` (3 essais) |
| Connaissances | `assets/knowledge/01…08_*.md` (présentation, catégories, budget, conseils, FAQ, règles du chatbot) |
| Application | `lib/services/chat_api_service.dart` (`http`, `10.0.2.2:8000` sur Android), `lib/providers/chat_provider.dart` (Provider global), `lib/screens/chatbot/chatbot_screen.dart`, `ExpenseProvider.chatStatsFor()` |
| Autres changements | Bouton dans `app_top_bar.dart`, `brand_logo.dart` et logo, refonte des couleurs (`context.colors`) dans environ 25 widgets, permission INTERNET, HTTP local autorisé en debug, `pubspec.yaml` (+ `http`) |

**Ce qui est envoyé à Gemini** (`llm_service.generate_answer`) :
- les consignes système ;
- un bloc « DONNÉES » : mois, budget, dépensé, reste, reste par jour, nombre de dépenses, % consommé, dépassement, total et catégories du mois précédent, totaux par catégorie ;
- les 3 extraits des fiches ;
- la question tapée.

Aucune description de dépense n'est envoyée. La réponse est lue dans `candidates[0].content.parts[].text`.

## 4. Exactitude des chiffres

| | A | B |
|---|---|---|
| Source des totaux | `expense_calculator` → `stats_calculator`, calculs en centimes | `ExpenseProvider.byCategory/spentIn` (additions de `double`), pas `stats_calculator` |
| Égal à l'écran Statistiques | **Testé** : un test compare le texte des deux écrans | Non testé. Résultats égaux en pratique, mais par un autre code |
| Qui écrit le chiffre final | Le code (`formatMad`) | **Gemini recopie** le chiffre ; aucune vérification après coup |
| Autres mois | Tous | Mois affiché sur l'accueil et le précédent seulement |

## 5. Robustesse

| Situation | A | B |
|-----------|---|---|
| Pas d'internet | Fonctionne | Erreur affichée, pas de réponse de repli |
| Serveur arrêté ou index vide | Sans objet | Erreur 503 ou erreur réseau, puis message d'erreur |
| Gemini lent | Sans objet | L'app abandonne après 60 s, mais le serveur peut attendre jusqu'à 3 × 120 s |
| Vrai téléphone | Fonctionne | `10.0.2.2` n'existe que sur l'émulateur, et le serveur écoute sur `127.0.0.1` : il faut `adb reverse` |
| Déconnexion | Historique détruit avec l'écran | `ChatProvider` global : **historique conservé pour le compte suivant** |

## 6. Tests et analyse

| | A (`statistiques`) | B (`origin/feature/tableau-de-bord`) |
|---|---|---|
| `flutter test` | **172 réussis**, dont 100 nouveaux (règles, service, planification, stockage, écrans, alertes) | **72 réussis** (aucun nouveau test, aucun test du chatbot) |
| `flutter analyze` | 0 erreur (uniquement les avertissements `material.dart` obsolète, déjà présents avant) | **7 erreurs** dans `lib/screens/stats_screen.dart` : fichier de 736 lignes **importé nulle part**, qui appelle des méthodes inexistantes (`summariesEndingAt`, `biggestExpenseIn`, `averagePerDay`…) |
| Tests du backend | Sans objet | Aucun |
| Chaque commit compile seul | Vérifié (worktree) | Non vérifié |

Autre constat sur B : il retire les **commentaires de documentation** (pas le code) de `stats_calculator.dart`, `stats_insights.dart`, `app_theme.dart` et de l'en-tête de `statistics_screen.dart`.

## 7. Conflits de fusion (simulation `git merge-tree`, rien d'écrit)

| Fichier | Type | Les deux versions | Résolution proposée |
|---------|------|-------------------|---------------------|
| `lib/models/chat_message.dart` | ajouté des deux côtés | B : `text`, `isUser`. A : `text`, `isUser`, `time`, `suggestions`, `plan` | Un seul modèle : les champs de A, avec `time` optionnel (heure actuelle par défaut) et un champ `source` (local ou Gemini). Le code de B (`ChatMessage(text:, isUser:)`) reste valide |
| `lib/screens/main_shell.dart` | contenu | B : icône Assistant en haut et refonte des couleurs. A : 6ᵉ onglet et libellés sur une ligne | Garder la version B ; ne pas reprendre l'onglet de A (Q1 produit) ; garder les libellés sur une ligne de A |
| `pubspec.lock` | contenu | B : ajoute `http`. A : lignes du SDK local | Prendre B, relancer `flutter pub get`, ne commiter que les lignes de `http` |
| `.idea/libraries/Dart_Packages.xml`, `Flutter_Plugins.xml` | supprimé (A, nettoyage `87898fa`) / modifié (B) | — | Garder supprimés : ce sont des fichiers d'éditeur |

**Fusion textuelle automatique, mais à vérifier par la compilation et les tests :**
- `expense_provider.dart` (des méthodes ajoutées des deux côtés) ;
- `dashboard_screen.dart`, `statistics_screen.dart`, `category_item.dart`, `category_totals_card.dart` (couleurs de B et limites de A) ;
- `.gitignore`.

Il y a aussi des doublons **logiques**, sans conflit textuel : deux écrans de chat (`chat_screen.dart` et `chatbot/chatbot_screen.dart`) et deux entrées « Assistant ».

## 8. Architecture cible et évaluation

> Un seul service de calcul (`expense_calculator.dart`), la logique de budget de A, et une couche de compréhension : Gemini en option, avec repli sur les règles locales. Gemini comprend, mais ne calcule jamais.

**Évaluation : réalisable, et c'est la bonne direction.** Il reste un choix à faire pour la couche Gemini :

| | Option 1 : « local d'abord, Gemini en renfort » | Option 2 : « Gemini routeur » |
|---|---|---|
| Principe | Les règles traitent la question. Si l'intention est `inconnu` ou une demande de conseil, l'app appelle le backend RAG existant | Gemini renvoie seulement un JSON (intention, catégorie, mois, montant) ; le moteur local calcule et rédige |
| Chiffres | Toujours locaux pour les questions chiffrées | Toujours locaux |
| Conseils RAG de B | **Conservés** | Perdus, ou à ajouter à côté |
| Travail sur le backend | **Aucun** | Nouvelle route, analyse du JSON, gestion des réponses invalides |
| Hors ligne | Questions chiffrées : fonctionne ; conseils : message de repli | Repli sur les règles |
| Tests | Faciles (faux `ChatApiService`) | Plus difficiles |

**Recommandé : option 1.** Elle garde le meilleur des deux versions sans réécrire le travail de la camarade, et la règle « Gemini ne calcule jamais » est respectée par construction.

## 9. Plan de fusion (après votre accord seulement)

1. **Avant** : décider du sort de `80f6f7b` (question T4). Vérifier `git status`. La sauvegarde `backup-statistiques` existe.
2. `git merge --no-ff origin/feature/tableau-de-bord` sur `statistiques`.
3. Résoudre les 5 conflits comme au §7, en montrant chaque conflit avant de le résoudre. Ne rien supprimer du code de la camarade sans vous le dire.
4. `flutter pub get`, `flutter analyze`, `flutter test`. Les 7 erreurs de `stats_screen.dart` resteront tant que la question T2 n'est pas tranchée.
5. Commit de fusion. Puis, en commits séparés après la fusion :
   1. `chatStatsFor` calculé via `expense_calculator`, avec un test d'égalité avec Statistiques ;
   2. un assistant unifié : `ChatProvider` contient l'historique et `ChatbotService` (proposition en attente) ; local d'abord, RAG en renfort ; repli si erreur ; historique effacé à la déconnexion ;
   3. les mentions (« simulation locale », « réponse générée par IA »), l'interrupteur Gemini dans Paramètres ;
   4. les tests : repli quand le backend est injoignable, aucune donnée envoyée si Gemini est désactivé, égalité des chiffres ;
   5. le README : lancement du backend, `adb reverse`.
6. `flutter analyze`, `flutter test`, `flutter build apk --debug`, puis **demande de confirmation** avant `git push origin statistiques`.
7. En cas de problème : `git merge --abort`, ou retour à `backup-statistiques`.

## 10. Questions ouvertes (avec réponse recommandée)

**T1. Option 1 ou option 2 pour Gemini ?**
Recommandé : option 1 (local d'abord, RAG en renfort), voir §8.

**T2. Que faire de `lib/screens/stats_screen.dart` (7 erreurs, importé nulle part) ?**
Recommandé : demander à la camarade si c'est un brouillon. Si oui, le retirer dans un commit séparé, avec son accord. Sinon, elle le termine. Tant qu'il reste, `flutter analyze` échoue.

**T3. Les commentaires de documentation retirés par B ?**
Recommandé : les rétablir (aucun changement de code) dans un commit séparé, après en avoir parlé avec elle. Ils servent à la présentation orale et à la relecture.

**T4. Le commit de sauvegarde `80f6f7b` ?**
Recommandé : l'annuler avec `git revert 80f6f7b` avant le push. C'est sans réécriture d'historique. La branche `backup-statistiques` le garde de toute façon.

**T5. Les fichiers `.idea` ?**
Recommandé : les garder supprimés, comme décidé dans `87898fa`.

**T6. Le modèle `ChatMessage` unique ?**
Recommandé : les champs de A, avec `time` optionnel et un champ `source` ; la compatibilité avec le code de B est gardée.

**T7. Délais d'attente du backend ?**
Recommandé : proposer à la camarade d'aligner les délais : 20 s par appel Gemini côté serveur, 30 s côté application, au lieu de 3 × 120 s contre 60 s.

**T8. Faire la fusion maintenant, ou attendre que la camarade corrige T2 et T7 sur sa branche ?**
Recommandé : fusionner maintenant (les erreurs sont isolées dans un fichier inutilisé), et traiter T2 et T7 ensemble ensuite.
