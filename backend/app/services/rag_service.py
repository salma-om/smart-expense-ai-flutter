"""Coordination du RAG : embedding, recherche, données, génération."""

from app.config import settings
from app.services.embedding_service import create_embeddings
from app.services.llm_service import generate_answer
from app.services.vector_store import search_documents


class RagService:
    def ask(self, question, stats=None):
        # 1. Chercher les passages de conseils proches de la question.
        query_embedding = create_embeddings([question])[0]
        chunks = search_documents(query_embedding, settings.TOP_K)

        context = "\n---\n".join(
            f"Source : {chunk['source']}\n"
            f"Section : {chunk['title']}\n"
            f"Contenu : {chunk['content']}"
            for chunk in chunks
        )

        # 2. Générer la réponse avec les données (si fournies) + les extraits.
        answer = generate_answer(question, context, stats)
        sources = [
            {"source": chunk["source"], "title": chunk["title"]}
            for chunk in chunks
        ]
        return {"answer": answer, "sources": sources}
