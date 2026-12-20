"""Configuration du backend, lue depuis backend/.env."""

from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    GEMINI_API_KEY: str
    GEMINI_EMBEDDING_MODEL: str = "text-embedding-004"
    GEMINI_CHAT_MODEL: str = "gemini-2.0-flash"
    GEMINI_BASE_URL: str = "https://generativelanguage.googleapis.com/v1beta"
    VECTORS_PATH: str = "./app/database/vectors.json"
    KNOWLEDGE_PATH: str = "../assets/knowledge"
    TOP_K: int = 3
    CHUNK_SIZE: int = 1200

    model_config = SettingsConfigDict(
        env_file=BACKEND_DIR / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
KNOWLEDGE_DIR = (BACKEND_DIR / settings.KNOWLEDGE_PATH).resolve()
VECTORS_FILE = (BACKEND_DIR / settings.VECTORS_PATH).resolve()
