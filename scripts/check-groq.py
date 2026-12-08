"""Minimal provider check: never print credentials or user measurements."""
import asyncio
import sys
from pathlib import Path
from dotenv import load_dotenv
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "backend"))
load_dotenv(Path(__file__).resolve().parent.parent / "backend" / ".env", override=True)
from app.assistant_provider import complete

async def main():
    reply = await complete([{"role": "user", "content": "Reply with exactly: RHIZON ready"}])
    print("Groq live request succeeded:", bool(reply.strip()))

asyncio.run(main())
