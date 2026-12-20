"""Schémas des requêtes reçues par l'API."""

from pydantic import BaseModel, Field


class CategoryStat(BaseModel):
    category: str
    amount: float


class ChatStats(BaseModel):
    """Agrégats calculés par l'application Flutter, jamais par le modèle."""

    month_label: str
    has_budget: bool = True
    budget: float = 0
    spent: float = 0
    remaining: float = 0
    per_day: float = 0
    expense_count: int = 0
    percent_used: float = 0
    is_over: bool = False
    overspend: float = 0
    previous_month_label: str | None = None
    previous_month_spent: float | None = None
    previous_month_categories: list[CategoryStat] = Field(default_factory=list)
    categories: list[CategoryStat] = Field(default_factory=list)


class ChatRequest(BaseModel):
    question: str = Field(min_length=2, max_length=2000)
    stats: ChatStats | None = None
