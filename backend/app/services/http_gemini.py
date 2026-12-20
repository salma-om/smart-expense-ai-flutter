"""Appels HTTP vers Gemini, avec nouvelles tentatives (réseau instable)."""

import time

import httpx

from app.config import settings

RETRIES = 3
BACKOFF = 1.5
RETRY_STATUS = {429, 500, 502, 503, 504}


def post_json(url, payload, timeout=120):
    """POST JSON avec 3 tentatives sur coupure réseau ou erreur 429/5xx."""
    last_error = None
    for attempt in range(1, RETRIES + 1):
        try:
            # Un client par appel : la connexion n'est pas réutilisée, ce qui
            # évite les coupures des proxys sur les connexions persistantes.
            with httpx.Client(timeout=timeout) as client:
                response = client.post(
                    url,
                    headers={
                        "x-goog-api-key": settings.GEMINI_API_KEY,
                        "Connection": "close",
                    },
                    json=payload,
                )
            if response.status_code in RETRY_STATUS and attempt < RETRIES:
                time.sleep(BACKOFF * attempt)
                continue
            return response
        except httpx.TransportError as error:
            last_error = error
            print(f"Gemini : tentative {attempt}/{RETRIES} échouée ({error!r})")
            if attempt < RETRIES:
                time.sleep(BACKOFF * attempt)
    raise RuntimeError(f"Gemini injoignable après {RETRIES} tentatives : {last_error}")
