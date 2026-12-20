"""Indexation initiale : à relancer après chaque modification des .md."""

from app.config import KNOWLEDGE_DIR, settings
from app.services.document_loader import load_documents
from app.services.embedding_service import create_embeddings
from app.services.vector_store import count, store_documents


def ingest():
    documents = load_documents(KNOWLEDGE_DIR, settings.CHUNK_SIZE)
    if not documents:
        raise ValueError(f"Aucun document Markdown trouvé dans {KNOWLEDGE_DIR}")

    print(f"{len(documents)} chunks trouvés.")
    print("Création des embeddings...")
    embeddings = create_embeddings([doc["content"] for doc in documents])

    store_documents(documents, embeddings)
    print(f"Indexation terminée : {count()} chunks dans vectors.json.")


if __name__ == "__main__":
    ingest()
