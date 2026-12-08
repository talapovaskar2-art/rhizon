"""Server-only Groq transport. Never return provider credentials or raw error bodies."""
import os
import httpx
from fastapi import HTTPException


async def complete(messages: list[dict]) -> str:
    key = os.getenv("GROQ_API_KEY", "")
    model = os.getenv("GROQ_MODEL", "openai/gpt-oss-20b")
    if not key:
        raise HTTPException(503, "ИИ-ассистент ещё не настроен на сервере")
    try:
        async with httpx.AsyncClient(timeout=60) as client:
            response = await client.post("https://api.groq.com/openai/v1/chat/completions",
                headers={"Authorization": f"Bearer {key}"},
                json={"model": model, "messages": messages,
                      "temperature": 0.35, "max_completion_tokens": 1800})
        if response.status_code == 429:
            raise HTTPException(429, "Лимит Groq временно исчерпан. Повторите запрос позже.")
        if response.status_code in (401, 403):
            raise HTTPException(503, "Серверный ключ Groq недействителен или не имеет доступа")
        if response.status_code != 200:
            raise HTTPException(502, "Groq временно недоступен. Повторите запрос.")
        answer = response.json()["choices"][0]["message"]["content"]
        if not isinstance(answer, str) or not answer.strip():
            raise HTTPException(502, "ИИ не вернул текстовый ответ. Повторите запрос.")
        return answer.strip()
    except (httpx.RequestError, KeyError, ValueError, IndexError):
        raise HTTPException(502, "Не удалось получить ответ Groq. Проверьте подключение сервера.")
