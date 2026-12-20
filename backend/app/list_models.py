
import httpx

from app.config import settings


def main():
    response = httpx.get(
        f"{settings.GEMINI_BASE_URL}/models",
        headers={"x-goog-api-key": settings.GEMINI_API_KEY},
        params={"pageSize": 100},
        timeout=60,
    )
    if not response.is_success:
        raise RuntimeError(f"Gemini {response.status_code} : {response.text[:300]}")

    for model in response.json().get("models", []):
        methods = ", ".join(model.get("supportedGenerationMethods", []))
        print(f"{model['name']}  [{methods}]")


if __name__ == "__main__":
    main()
