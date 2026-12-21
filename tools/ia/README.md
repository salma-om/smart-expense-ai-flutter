# IA de catégorisation — SmartExpense AI

L'application suggère la catégorie d'une dépense avec un **LLM pré-entraîné exécuté sur le téléphone**, sans Internet :

- **LLM** : Qwen3.5-4B (1er choix) ou Gemma 4 E4B, au format GGUF, exécuté par llama.cpp (plugin Flutter `llamadart`).
- **RAG** : avant chaque question, l'app cherche dans `assets/ml/lexique_categories.json` les mots reconnus (français, darija, marques marocaines) et les ajoute au message du modèle.
- **Sortie contrainte** : le modèle doit répondre en JSON `{"categorie": "...", "nouvelle": true|false}`.
- **Trois cas** : catégorie existante, nouvelle catégorie suggérée (créée seulement après confirmation, renommable), ou « Catégorie inconnue » si la description est trop vague.
- **Sans modèle installé** : l'app utilise le lexique, puis les anciens mots-clés. La source est toujours affichée.

Le code : `lib/ml/category_ai.dart` (LLM), `lib/ml/lexique_rag.dart` (RAG), `lib/screens/add_expense_screen.dart` (carte de suggestion), table SQLite `user_categories` (catégories créées).

## 1. Télécharger le modèle (une fois, sur le PC)

Le plus simple : **LM Studio** (https://lmstudio.ai). Recherche `Qwen3.5-4B` et télécharge la version **GGUF Q4_K_M** (environ 2,5 Go). Pour comparer, télécharge aussi `gemma-4-E4B-it` en GGUF Q4_K_M.

Les fichiers `.gguf` ne vont **jamais** dans Git (`.gitignore`).

## 2. Tester le modèle sur le PC (avant le téléphone)

1. Dans LM Studio : charger le modèle, onglet *Developer* → *Start server* (adresse `http://localhost:1234/v1`).
2. Lancer :

```bash
cd tools/ia
python evaluer_modele.py --url http://localhost:1234/v1 --model qwen3.5-4b --limite 20   # essai rapide
python evaluer_modele.py --url http://localhost:1234/v1 --model qwen3.5-4b              # 137 cas
python evaluer_modele.py --url http://localhost:1234/v1 --model qwen3.5-4b --sans-rag   # effet du RAG
```

Le nom après `--model` est celui affiché par LM Studio. Si le serveur refuse le format JSON, ajouter `--sans-schema`.

Le script affiche l'exactitude (globale et par type) et le temps moyen, et écrit les erreurs dans un CSV. **Référence à battre : 86,9 %** (simple recherche de mots dans le lexique).

`jeu_de_test.json` est écrit à part : ne jamais l'ajouter au lexique, sinon l'évaluation est faussée.

## 3. Installer sur le téléphone (câble USB)

```bash
flutter pub get
flutter run                       # installe l'app une première fois
adb shell mkdir -p /sdcard/Android/data/com.example.smart_expense_ai/files/models
adb push Qwen3.5-4B-Q4_K_M.gguf /sdcard/Android/data/com.example.smart_expense_ai/files/models/
```

Puis fermer et relancer l'app. La carte de suggestion affiche « Source : IA locale (Qwen3.5-4B-Q4_K_M.gguf) ».

- Un seul `.gguf` dans le dossier (sinon le premier par ordre alphabétique est utilisé).
- Téléphone avec peu de RAM (4 Go) : utiliser Qwen3.5-2B à la place.
- Le premier build télécharge les bibliothèques natives de llama.cpp : il faut Internet **pour compiler**, pas pour utiliser l'app.
- Android 10 minimum (`minSdk 29`).

## 4. Équipe

Chaque membre fait `git pull`, `flutter pub get`, puis copie le même `.gguf` sur son téléphone avec la commande `adb push` ci-dessus (le fichier peut venir du PC d'une seule personne). Sans modèle, l'app fonctionne quand même (mode lexique).
