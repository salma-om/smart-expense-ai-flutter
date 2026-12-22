"""Répartition d'un budget selon la priorité des catégories pour un étudiant.

Le modèle génératif ne fait aucun calcul : il recopie le texte produit ici.
"""

import re

# Déclencheurs : l'utilisateur demande une répartition chiffrée.
_ALLOCATION_WORDS = re.compile(
    r"répart|repart|allou|enveloppe|distribu", re.IGNORECASE
)

# Montant en dirhams dans la question : « 2 000 DH », « 1500,50 mad », « 3000 dirhams ».
_AMOUNT = re.compile(
    r"(\d[\d\s]*(?:[.,]\d+)?)\s*(?:mad|mads|dh|dhs|dirhams?|درهم)",
    re.IGNORECASE,
)

# Priorité de chaque catégorie pour un étudiant :
# (niveau, titre, ((catégorie, poids), ...)). Le poids est la part en % du budget.
# Les poids d'un même niveau sont proches : l'ordre reflète l'importance.
PRIORITY_TIERS = (
    (1, "Essentiels", (
        ("Logement & charges", 25),
        ("Alimentation", 25),
        ("Transport", 8),
        ("Études", 5),
        ("Santé", 3),
    )),
    (2, "Vie quotidienne", (
        ("Téléphone & Internet", 3),
        ("Hygiène & soins", 3),
    )),
    (3, "Confort", (
        ("Vêtements", 3),
        ("Équipement & réparation", 2),
        ("Abonnements numériques", 2),
        ("Frais administratifs", 2),
    )),
    (4, "Optionnel", (
        ("Loisirs & sorties", 5),
        ("Cadeaux & solidarité", 2),
        ("Autres", 2),
    )),
)

# Marge de sécurité réservée en plus des catégories.
SAVINGS = ("Épargne / imprévus", 10)


def _mad(value):
    """1 500 MAD : espace pour les milliers, pas de décimales."""
    return f"{value:,.0f}".replace(",", " ") + " MAD"


def _percent(amount, total):
    """Part en pourcentage avec virgule française : « 12,0 % »."""
    return f"{amount / total * 100:.1f}".replace(".", ",") + " %"


def _parse_amount(raw):
    """« 2 000,50 » -> 2000.5 : la virgule française est le séparateur décimal."""
    try:
        return float(raw.replace(" ", "").replace(",", "."))
    except ValueError:
        return None


def _total(question, stats):
    """Montant à répartir et sa provenance (question, sinon budget du mois)."""
    match = _AMOUNT.search(question)
    if match:
        amount = _parse_amount(match.group(1))
        if amount and amount > 0:
            return amount, "montant indiqué dans la question"
    if stats is not None and stats.has_budget and stats.budget > 0:
        return stats.budget, "budget du mois affiché"
    return None, ""


def _split(total, weights):
    """Montants entiers dont la somme vaut exactement [total] (plus fort reste)."""
    weight_sum = sum(weight for _, weight in weights)
    if weight_sum <= 0:
        return []
    exact = [total * weight / weight_sum for _, weight in weights]
    amounts = [int(value) for value in exact]
    missing = round(total) - sum(amounts)
    # Les dirhams restants vont aux catégories aux plus grandes décimales.
    order = sorted(
        range(len(exact)), key=lambda i: exact[i] - amounts[i], reverse=True
    )
    for offset in range(max(missing, 0)):
        amounts[order[offset % len(order)]] += 1
    return [(label, amounts[i]) for i, (label, _) in enumerate(weights)]


def allocation_block(question, stats=None):
    """Section PROPOSITION DE RÉPARTITION pour le prompt, ou chaîne vide."""
    if not _ALLOCATION_WORDS.search(question):
        return ""
    header = (
        "PROPOSITION DE RÉPARTITION (calculée par le backend, à recopier telle quelle)"
    )
    total, source = _total(question, stats)
    if total is None:
        return (
            f"{header}\n"
            "Aucun montant à répartir : demande à l'utilisateur le montant en MAD\n"
            "à répartir, ou de définir son budget mensuel dans l'application.\n"
        )
    total = float(round(total))
    weights = [
        item
        for _, _, categories in PRIORITY_TIERS
        for item in categories
    ] + [SAVINGS]
    amounts = dict(_split(total, weights))
    lines = [f"{header}\nTotal à répartir : {_mad(total)} ({source})"]
    for level, title, categories in PRIORITY_TIERS:
        tier_total = sum(amounts[category] for category, _ in categories)
        lines.append(
            f"Priorité {level} - {title} ({_percent(tier_total, total)}) :"
        )
        for category, _ in categories:
            lines.append(
                f"- {category} : {_mad(amounts[category])} "
                f"({_percent(amounts[category], total)})"
            )
    name = SAVINGS[0]
    lines.append(f"{name} : {_mad(amounts[name])} ({_percent(amounts[name], total)})")
    return "\n".join(lines) + "\n"
