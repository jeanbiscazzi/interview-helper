"""
Interview Helper (runs only on your machine).
Serves index.html and proxies Groq Whisper (STT) + OpenRouter (LLM).
Keys live in .env, never in the browser.
Run: start.bat (Windows) or ./start.sh (Linux/macOS), then open http://127.0.0.1:8765
"""
import os, json, pathlib, asyncio
from fastapi import FastAPI, UploadFile, File, Request, HTTPException
from fastapi.responses import StreamingResponse, FileResponse, PlainTextResponse
from fastapi.staticfiles import StaticFiles
import httpx
from dotenv import load_dotenv

HERE = pathlib.Path(__file__).parent
load_dotenv(HERE / ".env")

GROQ_KEY = os.getenv("GROQ_API_KEY", "").strip()
OR_KEY   = os.getenv("OPENROUTER_API_KEY", "").strip()
DEFAULT_MODEL = os.getenv("DEFAULT_MODEL", "anthropic/claude-sonnet-4.5")
STT_MODEL = os.getenv("STT_MODEL", "whisper-large-v3-turbo")
STT_LANG  = os.getenv("STT_LANG", "en")
PORT      = int(os.getenv("PORT", "8765"))

if not GROQ_KEY: print("[warn] GROQ_API_KEY missing")
if not OR_KEY:   print("[warn] OPENROUTER_API_KEY missing")

app = FastAPI(title="Interview Helper")

# One shared client: keeps TLS connections open, so each answer skips the handshake.
HTTP = httpx.AsyncClient(
    timeout=httpx.Timeout(120, connect=10),
    limits=httpx.Limits(max_keepalive_connections=10, keepalive_expiry=300),
)

# Groq free tier allows about 20 transcriptions per minute. On 429 we wait and
# retry, so no piece of the interviewer's speech is lost.
STT_RETRIES = 4

@app.on_event("shutdown")
async def _close():
    await HTTP.aclose()

@app.get("/warm")
async def warm():
    """Open the connection to OpenRouter before the first answer is needed."""
    if not OR_KEY:
        return {"ok": False}
    try:
        await HTTP.get("https://openrouter.ai/api/v1/key",
                       headers={"Authorization": f"Bearer {OR_KEY}"}, timeout=10)
    except Exception:
        pass
    return {"ok": True}

@app.get("/")
def root():
    return FileResponse(HERE / "index.html")

@app.get("/manifest.webmanifest")
def manifest():
    return FileResponse(HERE / "manifest.webmanifest", media_type="application/manifest+json")

@app.get("/sw.js")
def sw():
    return FileResponse(HERE / "sw.js", media_type="application/javascript")

@app.get("/icon.svg")
def icon_svg():
    return FileResponse(HERE / "icon.svg", media_type="image/svg+xml")

@app.get("/profile.md", response_class=PlainTextResponse)
def profile():
    for name in ("profile.md", "profile.example.md"):
        p = HERE / name
        if p.exists():
            return p.read_text(encoding="utf-8")
    return ""

@app.get("/instructions.md", response_class=PlainTextResponse)
def instructions():
    p = HERE / "instructions.md"
    return p.read_text(encoding="utf-8") if p.exists() else ""

@app.post("/stt")
async def stt(file: UploadFile = File(...)):
    if not GROQ_KEY:
        raise HTTPException(500, "GROQ_API_KEY missing in .env")
    audio = await file.read()
    if len(audio) < 2000:
        return {"text": ""}  # too small to be speech
    for attempt in range(STT_RETRIES + 1):
        r = await HTTP.post(
            "https://api.groq.com/openai/v1/audio/transcriptions",
            headers={"Authorization": f"Bearer {GROQ_KEY}"},
            files={"file": ("chunk.webm", audio, "audio/webm")},
            data={"model": STT_MODEL, "language": STT_LANG,
                  "response_format": "json", "temperature": "0"},
            timeout=30,
        )
        if r.status_code == 429 and attempt < STT_RETRIES:
            try:
                wait = float(r.headers.get("retry-after", "1.5"))
            except ValueError:
                wait = 1.5
            print(f"[stt] 429, retry {attempt + 1} in {min(wait, 6):.1f}s", flush=True)
            await asyncio.sleep(min(max(wait, 0.5), 6))
            continue
        if r.status_code != 200:
            raise HTTPException(r.status_code, r.text)
        return r.json()

@app.post("/llm")
async def llm(req: Request):
    if not OR_KEY:
        raise HTTPException(500, "OPENROUTER_API_KEY missing in .env")
    body = await req.json()
    model = body.get("model", DEFAULT_MODEL)
    messages = body["messages"]

    async def gen():
        async with HTTP.stream(
            "POST",
            "https://openrouter.ai/api/v1/chat/completions",
            headers={
                "Authorization": f"Bearer {OR_KEY}",
                "Content-Type": "application/json",
                "HTTP-Referer": f"http://127.0.0.1:{PORT}",
                "X-Title": "Interview Helper (local)",
            },
            json={"model": model, "stream": True,
                  "messages": messages, "max_tokens": 300,
                  "temperature": 0.6,
                  # route to the provider with the fastest first token
                  "provider": {"sort": "latency"}},
        ) as r:
            if r.status_code != 200:
                err = await r.aread()
                yield f"data: {json.dumps({'error': err.decode('utf-8','ignore')})}\n\n"
                return
            async for line in r.aiter_lines():
                if line: yield f"{line}\n\n"

    return StreamingResponse(gen(), media_type="text/event-stream")
