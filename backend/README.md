# Backend RAG — SmartExpense AI

## Démarrage

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
python -m app.ingest
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Clé gratuite : https://aistudio.google.com/apikey

## Vérification

- `http://127.0.0.1:8000/health` : doit afficher `indexed_chunks` > 0.
- `http://127.0.0.1:8000/docs` : Swagger, route `POST /chat`.

## Notes

- Les documents sont lus dans `../assets/knowledge` : une seule source de vérité.
- Le `README.md` de ce dossier n'est pas indexé (règles de rédaction, pas un conseil).
- Les vecteurs sont stockés dans `app/database/vectors.json` : similarité cosinus en Python, aucune base vectorielle à installer.
- Relance `python -m app.ingest` après chaque modification des `.md`.
- Les noms de modèles Gemini évoluent : `GEMINI_EMBEDDING_MODEL` et `GEMINI_CHAT_MODEL` se changent dans `.env` sans toucher au code. Liste-les avec `https://generativelanguage.googleapis.com/v1beta/models?key=TA_CLE`.
- Après un changement de modèle d'embedding, relance `python -m app.ingest` : les vecteurs de `vectors.json` doivent avoir la même dimension que la question.
- `.env` est lu au démarrage : redémarre `uvicorn` après chaque modification.
- Une erreur 500 sur `/chat` affiche maintenant le message d'origine de Gemini dans l'app (et dans le terminal `uvicorn`).
- Le serveur écoute sur `127.0.0.1` : la clé ne doit pas être exposée sur le Wi-Fi.
- En production, passer en HTTPS (le debug Android autorise le HTTP local).
