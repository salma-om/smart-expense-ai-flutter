"""Transformation du texte en vecteurs avec l'API Gemini (Google AI Studio)."""

from app.config import settings
from app.services.http_gemini import post_json

EMBED_URL = (
    f"{settings.GEMINI_BASE_URL}/models/"
    f"{settings.GEMINI_EMBEDDING_MODEL}:batchEmbedContents"
)

# L'API accepte jusqu'à 100 textes par requête ; 20 garde des requêtes courtes.
BATCH_SIZE = 20


def create_embeddings(texts):
    """Renvoie un vecteur par texte, dans le même ordre."""
    if not texts:
        return []

    vectors = []
    for start in range(0, len(texts), BATCH_SIZE):
        batch = texts[start:start + BATCH_SIZE]
        response = post_json(
            EMBED_URL,
            {
                "requests": [
                    {
                        "model": f"models/{settings.GEMINI_EMBEDDING_MODEL}",
                        "content": {"parts": [{"text": text}]},
                    }
                    for text in batch
                ],
            },
        )
        if not response.is_success:
            raise RuntimeError(
                f"Gemini embeddings {response.status_code} : {response.text[:300]}"
            )
        vectors.extend(item["values"] for item in response.json()["embeddings"])
    return vectors
