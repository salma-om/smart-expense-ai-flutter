"""Génération de la réponse : données chiffrées + extraits, envoyés à Gemini."""

from app.config import settings
from app.services.budget_plan import allocation_block
from app.services.http_gemini import post_json

CHAT_URL = (
    f"{settings.GEMINI_BASE_URL}/models/"
    f"{settings.GEMINI_CHAT_MODEL}:generateContent"
)

INSTRUCTIONS = """Tu es SmartExpense AI, un assistant qui aide les étudiants à gérer leur budget.
Réponds en français, simplement, en trois phrases maximum (la liste des
enveloppes d'une répartition ne compte pas dans cette limite).
Tu réponds uniquement aux questions sur SmartExpense AI et sur la gestion d'un budget étudiant.
Pour toute autre question, même si tu connais la réponse (culture générale, actualité, code, etc.),
ne réponds pas au fond : dis en une phrase que tu es l'assistant budget de SmartExpense AI
et propose une question sur l'application ou le budget.
Pour tout chiffre personnel (montants, totaux, classements, comparaisons),
utilise UNIQUEMENT la section DONNÉES et recopie les valeurs telles quelles.
Si la question porte sur les dépenses de l'utilisateur et que DONNÉES est vide,
réponds que tu n'as pas accès à ses données personnelles.
Pour les conseils, utilise les EXTRAITS fournis et ignore ceux hors sujet.
Ne calcule et n'invente jamais de montant financier.
Si une section PROPOSITION DE RÉPARTITION est fournie, recopie ses catégories,
montants et pourcentages tels quels, regroupés par niveau de priorité du plus
essentiel au moins essentiel, sans recalculer ni arrondir, et précise en une
phrase que c'est une suggestion non enregistrée dans l'application.
Si les informations sont insuffisantes, dis-le.
Donne des conseils généraux, pas un conseil financier professionnel."""


def _mad(value):
    """1 500,00 MAD : virgule française, espace pour les milliers."""
    return f"{value:,.2f}".replace(",", " ").replace(".", ",") + " MAD"


def _stats_block(stats):
    """Texte des DONNÉES ; chaîne vide si l'application n'a rien envoyé."""
    if stats is None:
        return ""
    lines = [f"Mois affiché : {stats.month_label}"]
    if stats.has_budget:
        lines.append(
            f"Budget : {_mad(stats.budget)} | Dépensé : {_mad(stats.spent)} | "
            f"Reste : {_mad(stats.remaining)} | Reste par jour : {_mad(stats.per_day)}"
        )
        percent_text = f"{stats.percent_used:.1f}".replace(".", ",")
        lines.append(f"Part du budget consommée : {percent_text} %")
        if stats.is_over:
            lines.append(f"Dépassement du budget : {_mad(stats.overspend)}")
    else:
        lines.append("Budget : aucun budget défini pour ce mois.")
    lines.append(f"Nombre de dépenses : {stats.expense_count}")
    if stats.previous_month_label and stats.previous_month_spent is not None:
        previous_line = (
            f"Mois précédent ({stats.previous_month_label}) : "
            f"{_mad(stats.previous_month_spent)} dépensés"
        )
        if stats.previous_month_categories:
            previous_line += " · " + " · ".join(
                f"{c.category} {_mad(c.amount)}"
                for c in stats.previous_month_categories
            )
        lines.append(previous_line)
    if stats.categories:
        lines.append(
            "Catégories (de la plus chère à la moins chère) : "
            + " · ".join(
                f"{c.category} {_mad(c.amount)}" for c in stats.categories
            )
        )
    else:
        lines.append("Catégories : aucune dépense ce mois-ci.")
    return "\n".join(lines)


def generate_answer(question, context, stats=None):
    stats_block = _stats_block(stats)
    data_section = (
        f"DONNÉES DE L'UTILISATEUR (calculées par l'application)\n{stats_block}\n\n"
        if stats_block
        else ""
    )
    # Répartition chiffrée demandée : calculée ici, jamais par le modèle.
    plan_section = allocation_block(question, stats)
    if plan_section:
        plan_section += "\n"
    response = post_json(
        CHAT_URL,
        {
            "systemInstruction": {"parts": [{"text": INSTRUCTIONS}]},
            "contents": [
                {
                    "role": "user",
                    "parts": [
                        {
                            "text": (
                                f"{data_section}"
                                f"{plan_section}"
                                f"EXTRAITS DES DOCUMENTS\n{context}\n\n"
                                f"QUESTION\n{question}"
                            ),
                        },
                    ],
                },
            ],
            "generationConfig": {"temperature": 0.2},
        },
    )
    if not response.is_success:
        raise RuntimeError(
            f"Gemini chat {response.status_code} : {response.text[:300]}"
        )

    data = response.json()
    candidates = data.get("candidates") or []
    if not candidates:
        raise RuntimeError(
            f"Gemini chat : aucune réponse ({data.get('promptFeedback')})"
        )

    parts = candidates[0].get("content", {}).get("parts", [])
    text_parts = [part["text"] for part in parts if part.get("text")]
    text = "".join(text_parts).strip()
    if not text:
        reason = candidates[0].get("finishReason")
        raise RuntimeError(f"Gemini chat : réponse vide (finishReason={reason})")
    return text
