"""Stockage des vecteurs dans un fichier JSON, recherche par similarité cosinus."""

import json
import math

from app.config import VECTORS_FILE


def _load():
    if not VECTORS_FILE.exists():
        return []
    return json.loads(VECTORS_FILE.read_text(encoding="utf-8"))


def count():
    return len(_load())


def store_documents(documents, embeddings):
    """Écrit tous les morceaux (texte, source, titre, vecteur) dans vectors.json."""
    items = [
        {
            "source": doc["source"],
            "title": doc["title"],
            "content": doc["content"],
            "embedding": [round(v, 6) for v in embedding],
        }
        for doc, embedding in zip(documents, embeddings)
    ]
    VECTORS_FILE.parent.mkdir(parents=True, exist_ok=True)
    VECTORS_FILE.write_text(
        json.dumps(items, ensure_ascii=False),
        encoding="utf-8",
    )


def _cosine(a, b):
    dot = sum(x * y for x, y in zip(a, b))
    norm = math.sqrt(sum(x * x for x in a)) * math.sqrt(sum(y * y for y in b))
    return dot / norm if norm else 0.0


def search_documents(query_embedding, top_k=3):
    """Renvoie les morceaux les plus proches de la question."""
    items = _load()
    if not items:
        return []
    # Si le modèle d'embedding a changé, les dimensions ne correspondent plus.
    if len(items[0]["embedding"]) != len(query_embedding):
        raise RuntimeError(
            "Index obsolète : relance python -m app.ingest après un changement "
            "de GEMINI_EMBEDDING_MODEL."
        )
    ranked = sorted(
        items,
        key=lambda item: _cosine(query_embedding, item["embedding"]),
        reverse=True,
    )[:top_k]
    return [
        {
            "content": item["content"],
            "source": item["source"],
            "title": item["title"],
        }
        for item in ranked
    ]
