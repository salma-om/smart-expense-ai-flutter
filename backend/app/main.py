"""API FastAPI consommée par l'application Flutter."""

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.models.schemas import ChatRequest
from app.services.rag_service import RagService
from app.services.vector_store import count

app = FastAPI(
    title="SmartExpense AI - RAG API",
    description="Assistant financier pour étudiants",
    version="1.0.0",
)

# Développement local uniquement.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

rag = RagService()


@app.get("/")
def home():
    return {"message": "SmartExpense AI RAG API fonctionne !"}


@app.get("/health")
def health():
    return {
        "status": "online",
        "indexed_chunks": count(),
        "chat_model": settings.GEMINI_CHAT_MODEL,
        "embedding_model": settings.GEMINI_EMBEDDING_MODEL,
    }


@app.post("/chat")
def chat(request: ChatRequest):
    if count() == 0:
        raise HTTPException(
            status_code=503,
            detail="Index vide : lancez d'abord python -m app.ingest",
        )
    try:
        return rag.ask(request.question, request.stats)
    except Exception as error:
        # Le message d'origine (souvent celui de Gemini) remonte jusqu'à l'app.
        print("Erreur RAG :", repr(error))
        raise HTTPException(status_code=500, detail=f"Erreur backend : {error}")
