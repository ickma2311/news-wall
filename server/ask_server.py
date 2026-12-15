#!/usr/bin/env python3
"""Local server for News Wall: serves the page and answers AI follow-up questions.

  pip install anthropic
  ant auth login            # or set ANTHROPIC_API_KEY in your own shell
  python3 server/ask_server.py --refresh

The key stays in this process. The page never sees it.

PICO headset: WebXR needs a secure page (HTTPS or localhost). With the headset on USB:
  adb reverse tcp:8000 tcp:8000
then open http://localhost:8000 in the PICO browser.

POST /api/ask  {"card": {...}, "question": "..."}  ->  {"answer": "...", "model": "..."}
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUBLIC = {"/", "/index.html", "/app.js", "/xr.js", "/style.css", "/data/cards.json"}
MAX_QUESTION = 300
MODEL = "claude-opus-5-5"

SYSTEM = (
    "You answer follow-up questions about one news card on a news wall. "
    "The card has a headline, a short summary and source links. "
    "Answer in plain, simple English, in at most 80 words. "
    "Use only what the card says and general background knowledge. "
    "If the card does not give the answer, say so and point to the source link. "
    "Do not invent numbers, dates or quotes. Do not reproduce article text."
)

_client = None


def client():
    global _client
    if _client is None:
        import anthropic  # imported late, so the page still serves without the SDK

        _client = anthropic.Anthropic()
    return _client


def answer(card: dict, question: str, model: str) -> str:
    card_text = (
        f"Date: {card.get('date', '')}\nHeadline: {card.get('headline', '')}\n"
        f"Summary: {card.get('summary', '')}\nSources: {', '.join(card.get('sources') or []) or 'none'}"
    )
    resp = client().beta.messages.create(
        model=model,
        max_tokens=1024,
        system=SYSTEM,
        output_config={"effort": "low"},
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",
        messages=[{"role": "user", "content": f"<card>\n{card_text}\n</card>\n\nQuestion: {question}"}],
    )
    if resp.stop_reason == "refusal":
        return "The AI did not answer this question. Try another question."
    return "".join(b.text for b in resp.content if b.type == "text").strip() or "No answer."


def offline_answer(card: dict) -> str:
    """Answer with no AI: repeat what the card says. Always labeled, so nobody takes it for an AI answer."""
    from urllib.parse import urlparse

    src = ", ".join((urlparse(u).hostname or u).removeprefix("www.") for u in card.get("sources") or []) or "the DailyChat episode page"
    summary = card.get("summary") or card.get("headline", "")
    return f"[Offline mode, no AI] The card says: {summary} For more, read {src}."


class Handler(SimpleHTTPRequestHandler):
    model = MODEL
    offline = False

    def _json(self, code: int, body: dict):
        raw = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self):
        path = self.path.split("?", 1)[0].split("#", 1)[0]
        if path not in PUBLIC:  # never serve .git, tools, tests or this file
            self.send_error(404)
            return
        super().do_GET()

    def do_POST(self):
        if self.path.split("?", 1)[0] != "/api/ask":
            self.send_error(404)
            return
        try:
            n = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(min(n, 20_000)) or b"{}")
            card, q = body.get("card") or {}, str(body.get("question") or "").strip()
        except (ValueError, json.JSONDecodeError):
            return self._json(400, {"error": "The request is not valid JSON."})
        if not q or not card.get("headline"):
            return self._json(400, {"error": "Send a card and a question."})
        if len(q) > MAX_QUESTION:
            return self._json(400, {"error": f"Keep the question under {MAX_QUESTION} characters."})
        if self.offline:
            return self._json(200, {"answer": offline_answer(card), "model": "offline"})
        try:
            return self._json(200, {"answer": answer(card, q, self.model), "model": self.model})
        except ImportError:
            return self._json(503, {"error": "The AI service is off: install the anthropic package (pip install anthropic)."})
        except Exception as e:  # noqa: BLE001 - report every failure to the page in plain words
            name = type(e).__name__
            if name in ("AuthenticationError", "PermissionDeniedError") or "credentials" in str(e).lower():
                return self._json(503, {"error": "The AI service has no sign-in. Run `ant auth login` or set ANTHROPIC_API_KEY, then restart."})
            if name == "RateLimitError":
                return self._json(429, {"error": "The AI service is busy. Try again in a minute."})
            self.log_error("ask failed: %s", name)
            return self._json(502, {"error": f"The AI service failed ({name})."})


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="News Wall local server")
    ap.add_argument("--host", default="127.0.0.1", help="use 0.0.0.0 to serve on your network (default 127.0.0.1)")
    ap.add_argument("--port", type=int, default=8000)
    ap.add_argument("--model", default=MODEL)
    ap.add_argument("--offline", action="store_true", help="no AI: answers repeat the card, with an [Offline mode] label")
    ap.add_argument("--refresh", action="store_true", help="rebuild data/cards.json from the live feed first")
    a = ap.parse_args(argv)
    if a.refresh:
        rc = subprocess.call([sys.executable, str(ROOT / "tools" / "build_cards.py")])
        if rc:
            print("Refresh failed. The page uses the cards.json that is already there.", file=sys.stderr)
    Handler.model = a.model
    Handler.offline = a.offline
    srv = ThreadingHTTPServer((a.host, a.port), partial(Handler, directory=str(ROOT)))
    print(f"News Wall on http://{'localhost' if a.host in ('127.0.0.1', '0.0.0.0') else a.host}:{a.port}  (model {'offline' if a.offline else a.model})")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
