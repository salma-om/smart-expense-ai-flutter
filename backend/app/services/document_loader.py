"""Lecture des documents Markdown et découpage en morceaux."""

import re
from pathlib import Path


def split_long_text(text, max_size):
    """Coupe un long paragraphe sur un espace, au plus près de max_size."""
    parts = []
    while len(text) > max_size:
        cut = text.rfind(" ", 0, max_size)
        if cut < max_size // 2:
            cut = max_size
        parts.append(text[:cut].strip())
        text = text[cut:].lstrip()
    if text.strip():
        parts.append(text.strip())
    return parts


def _files_to_index(folder):
    """Les documents numérotés (01_..., 08_...) s'ils existent, sinon les .md."""
    paths = sorted(Path(folder).glob("*.md"))
    numbered = [p for p in paths if re.match(r"^\d{2}_", p.name)]
    if numbered:
        return numbered
    # Le README décrit les règles de rédaction, ce n'est pas une réponse.
    return [p for p in paths if not p.name.startswith("README")]


def load_documents(folder, max_size=1200):
    """Un titre ## = un morceau autonome, avec sa source et son titre."""
    documents = []
    for path in _files_to_index(folder):
        sections = re.split(r"(?m)^##\s+", path.read_text(encoding="utf-8"))
        for section in sections:
            if not section.strip():
                continue
            lines = section.strip().splitlines()
            title, body = lines[0].strip(), "\n".join(lines[1:]).strip()
            if not body:
                continue
            for part in split_long_text(body, max_size):
                documents.append({
                    "source": path.name,
                    "title": title,
                    "content": f"{title}\n{part}",
                })
    return documents
