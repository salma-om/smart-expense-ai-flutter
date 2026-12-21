# Comparaison des deux assistants : vue produit

Projet : SmartExpense AI (ENIAD Berkane, mini-projet 07).
Date de l'analyse : 20/12/2026.

| Version | Branche | Commits analysés |
|---------|---------|------------------|
| **A : chatbot local à règles** | `statistiques` | `b922b26` → `1497aad`, puis sauvegarde `80f6f7b` |
| **B : chatbot RAG avec Gemini** | `origin/feature/tableau-de-bord` | `2bf766c`, `81928f2` (ghizlane123456789) |

Ce document compare **ce que voit et ce que peut faire l'utilisateur**. L'architecture, les conflits et le plan de fusion sont dans `comparaison_technique.md`.

## 1. Ce que fait chaque version, en une phrase

- **A (local)** : l'application comprend des questions simples par mots-clés. Elle calcule les réponses avec les fonctions de l'écran Statistiques, et peut **planifier un budget par catégorie** avec confirmation. Tout reste sur le téléphone.
- **B (Gemini + RAG)** : l'application envoie la question et les totaux du mois à un petit serveur Python. Ce serveur cherche les passages utiles dans 8 fiches de conseils (« RAG ») et demande à Gemini d'écrire une réponse en français naturel.

**Le RAG en bref** (Retrieval-Augmented Generation, génération augmentée par recherche) : le texte des fiches `assets/knowledge/*.md` est découpé en morceaux. Chaque morceau est transformé en vecteur par Gemini, et ces vecteurs sont rangés dans `vectors.json`. À chaque question, le serveur cherche les 3 morceaux les plus proches (similarité cosinus), puis les donne à Gemini avec les totaux du mois. Gemini rédige la réponse à partir de ces éléments.

**Le dossier `backend/`** : c'est ce serveur FastAPI (Python). Il expose `POST /chat` et `GET /health`, garde la clé Gemini côté serveur (fichier `backend/.env`), et doit tourner sur un ordinateur pendant la démo.

## 2. Tableau comparatif

| Critère | A : local à règles | B : Gemini + RAG |
|---------|--------------------|------------------|
| Questions en langage libre | Limité : mots-clés et synonymes, 7 intentions | **Très bon** : phrases libres, reformulations |
| Conseils (économiser, épargner) | Non | **Oui**, à partir de 8 fiches rédigées |
| Exactitude des chiffres | **Garantie** : calcul local, testé égal à Statistiques | Probable : totaux calculés par l'app, mais **réécrits par Gemini**, sans vérification ni test |
| Mois accessibles | Tous (« en mars », « mois dernier ») | Seulement le mois affiché sur l'accueil et le précédent |
| Planification du budget | **Oui** : répartition ajustable, validation, confirmation, limites enregistrées, alertes | Non |
| Fonctionne sans internet | **Oui** | Non : message « Impossible de joindre l'assistant » |
| Fonctionne sur un vrai téléphone | **Oui** | Émulateur seulement (adresse `10.0.2.2`), sauf réglage `adb reverse` |
| Mise en route pour la démo | Aucune | Python, environnement virtuel, clé Gemini, `ingest`, `uvicorn` lancé |
| Données envoyées hors du téléphone | Aucune | Question tapée + totaux du mois et du mois précédent (sans descriptions), vers Google |
| Historique à la déconnexion | Effacé | **Conservé** : le compte suivant voit la conversation précédente |
| Mention obligatoire | « simulation locale » sur chaque réponse, « résultat illustratif » sur la proposition | Note « seuls les totaux sont envoyés » ; aucune mention « réponse générée par IA » |
| Emplacement du bouton | 6ᵉ onglet « Assistant » dans la barre du bas | Icône robot en haut à droite, sur toutes les pages |
| Tests | 100 nouveaux tests (172 au total, tous verts) | Aucun nouveau test (72, tous verts) |

## 3. Ce que chaque version fait de mieux

**Version A (local)**
- Les chiffres sont toujours justes et identiques à Statistiques, pour n'importe quel mois.
- La planification du budget est complète : refus des montants invalides, ajustement, confirmation, enregistrement, alertes sur l'accueil et dans Statistiques.
- Elle marche partout, tout de suite, sans internet ni serveur. C'est le plus sûr pour une démonstration.
- Elle est respectueuse de la vie privée : rien ne sort du téléphone.

**Version B (Gemini + RAG)**
- La conversation est naturelle : elle comprend des phrases que les règles ne reconnaissent pas.
- Elle donne de vrais conseils, tirés de fiches écrites par l'équipe (base de connaissances), avec les sources.
- Sa conception de la sécurité est bonne : la clé reste sur le serveur, jamais dans l'application ; Gemini a pour consigne de ne jamais inventer de montant.
- L'interface est soignée : écran d'accueil, suggestions, animation « en train d'écrire », logo de marque.

## 4. Emplacement du bouton « Assistant »

| | A : 6ᵉ onglet en bas | B : icône dans la barre du haut |
|---|---|---|
| Visibilité | Très visible, avec son libellé | Moins visible (icône seule, 19 px) |
| Barre du bas | Le bouton « + » n'est plus centré ; 6 éléments sur 360 px | **Inchangée** : 5 éléments, « + » centré |
| Accès | Un onglet de plus | Depuis **toutes** les pages, retour avec la flèche |
| Conversation gardée en changeant d'onglet | Oui (l'onglet reste en mémoire) | Oui, car l'historique est dans un Provider |
| Cohérence | Les onglets servent aux écrans de données (accueil, dépenses, stats, paramètres) | Un assistant est un outil transversal : un accès en haut lui convient bien |

**Recommandation : garder l'icône de la barre du haut (version B)**, en y ajoutant un libellé d'aide et la même icône `smart_toy`.
1. La barre du bas reste comme l'équipe l'a conçue, avec le « + » au centre.
2. L'assistant est un outil transversal, accessible depuis chaque page.
3. C'est moins de conflits dans `main_shell.dart`, un fichier partagé.

Contrepartie : il faut déplacer l'historique et la proposition de budget dans un Provider pour qu'ils survivent à la fermeture de l'écran. C'est déjà le modèle de la version B, qui sera étendu.

## 5. Combinaison recommandée

**Un seul assistant, une seule icône, deux moteurs :**

1. **Questions chiffrées** (total, budget restant, catégorie principale, comparaison, planification) : **toujours le moteur local**. Les chiffres sont exacts, la réponse fonctionne hors ligne, et la planification exige une confirmation.
2. **Questions que les règles ne comprennent pas, ou demandes de conseil** : **Gemini + RAG**, s'il est activé et joignable. Il reçoit les totaux calculés par `expense_calculator.dart`.
3. **Gemini indisponible** (pas d'internet, serveur éteint, erreur) : retour au moteur local, avec le message d'aide et les 3 exemples cliquables. Rien ne plante.
4. **Gemini ne calcule jamais et n'écrit jamais rien** : la planification et l'enregistrement restent locaux, avec confirmation.
5. **Mentions** : « simulation locale » sur les réponses locales, « réponse générée par IA (Gemini) · conseils généraux » sur les réponses Gemini, « résultat illustratif » sur la proposition de budget.

## 6. Questions ouvertes (avec réponse recommandée)

1. **Emplacement du bouton Assistant ?**
   **Recommandé :** l'icône de la barre du haut (version B). L'onglet du bas de la version A est retiré : c'est votre propre code, retiré avec votre accord.

2. **Quelles questions partent vers Gemini ?**
   **Recommandé :** seulement celles que les règles ne comprennent pas (intention `inconnu`) et les demandes de conseil (« comment économiser… »). Les chiffres sont toujours donnés par le moteur local.

3. **Gemini activé par défaut ?**
   **Recommandé :** non. Un interrupteur « Assistant en ligne (Gemini) » dans Paramètres, **désactivé par défaut**, avec le texte « la question et les totaux du mois sont envoyés à Google ». La démo fonctionne alors sans serveur, et l'envoi de données est un choix explicite.

4. **Quelle mention sur les réponses Gemini ?**
   **Recommandé :** « Réponse générée par IA (Gemini) · conseils généraux, peut contenir des erreurs ». Les réponses locales gardent « simulation locale ».

5. **Historique à la déconnexion ?**
   **Recommandé :** l'effacer (correction de la version B), pour que le compte suivant ne voie pas l'ancienne conversation.

6. **Démo sur un vrai téléphone avec Gemini ?**
   **Recommandé :** brancher en USB et lancer `adb reverse tcp:8000 tcp:8000`, à documenter dans le README. Ne pas ouvrir le serveur au Wi-Fi.

7. **Quel mois pour Gemini ?**
   **Recommandé :** le mois compris dans la question par le moteur local (par exemple « en novembre »), sinon le mois en cours. Aujourd'hui, la version B envoie toujours le mois affiché sur l'accueil.
