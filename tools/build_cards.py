#!/usr/bin/env python3
"""Build data/cards.json for News Wall from the public DailyChat feed.

Content rule: keep only headlines, short summaries and links. Never copy article text or images.
The summary is the first sentence of DailyChat's own story summary (DailyChat writes its own
summaries; it does not copy news sites), cut to SUMMARY_MAX characters.

Usage:
  python3 tools/build_cards.py                       # live feed + the newest 3 episode pages
  python3 tools/build_cards.py --days 1 --out data/cards.json
  python3 tools/build_cards.py --feed-file f.xml --page-dir pages/   # offline (tests)

Exit code 1 when the result has 0 cards: an empty wall is a failure, not a run.
Standard library only.
"""
from __future__ import annotations

import argparse
import datetime as dt
import html
import json
import re
import sys
import urllib.request
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlparse
from xml.etree import ElementTree as ET

FEED_URL = "https://dailychat.net/feeds/en.xml"
PAGE_URL = "https://dailychat.net/{date}"
SUMMARY_MAX = 220
NS = {"itunes": "http://www.itunes.com/dtds/podcast-1.0.dtd"}
CHAPTER_RE = re.compile(r"^\d{1,2}:\d{2}(:\d{2})?\s")
DATE_RE = re.compile(r"(\d{4}-\d{2}-\d{2})")
CHIP_WORDS = re.compile(
    r"\b(chips?|gpus?|tpus?|npus?|silicon|semiconductor\w*|foundry|fab|wafer|nvidia|amd|intel|tsmc|arm|"
    r"qualcomm|maia|trainium|inferentia|rubin|blackwell|panther lake|hbm|racks?|data ?cent(er|re)s?|vllm|inference engine)\b",
    re.I,
)
USER_AGENT = "news-wall-builder/1.0 (+https://dailychat.net/)"


def fetch(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8", "replace")


def kind_of(text: str) -> str:
    return "chip" if CHIP_WORDS.search(text) else "ai"


def first_sentence(text: str, limit: int = SUMMARY_MAX) -> str:
    text = " ".join(text.split())
    m = re.search(r"^(.+?[.!?])(\s|$)", text)
    s = m.group(1) if m else text
    if len(s) > limit:
        s = s[: limit - 1].rsplit(" ", 1)[0] + "…"
    return s


# ---------- feed ----------
class _Text(HTMLParser):
    """Collect <li> texts and plain text of a small HTML fragment."""

    def __init__(self):
        super().__init__()
        self.items: list[str] = []
        self._li: list[str] | None = None

    def handle_starttag(self, tag, attrs):
        if tag == "li":
            self._li = []

    def handle_endtag(self, tag):
        if tag == "li" and self._li is not None:
            self.items.append(" ".join("".join(self._li).split()))
            self._li = None

    def handle_data(self, data):
        if self._li is not None:
            self._li.append(data)


def parse_feed(xml_text: str) -> list[dict]:
    root = ET.fromstring(xml_text)
    episodes = []
    for item in root.iter("item"):
        link = (item.findtext("link") or "").strip()
        guid = (item.findtext("guid") or "").strip()
        m = DATE_RE.search(link) or DATE_RE.search(guid) or DATE_RE.search(item.findtext("title") or "")
        if not m:
            continue
        date = m.group(1)
        title = (item.findtext("title") or "").strip()
        title = re.sub(rf"^{date}\s*·\s*", "", title)
        enc = item.find("enclosure")
        dur = item.findtext("itunes:duration", default="0", namespaces=NS) or "0"
        desc = item.findtext("description") or ""
        if "&lt;" in desc:  # double-escaped HTML
            desc = html.unescape(desc)
        p = _Text()
        p.feed(desc)
        headlines = [t for t in p.items if t and not CHAPTER_RE.match(t)]
        episodes.append({
            "date": date,
            "title": title,
            "page": link or PAGE_URL.format(date=date),
            "audio": enc.get("url") if enc is not None else None,
            "duration_s": _seconds(dur),
            "headlines": headlines,
        })
    episodes.sort(key=lambda e: e["date"], reverse=True)
    return episodes


def _seconds(v: str) -> int:
    parts = [int(float(x)) for x in v.strip().split(":") if x]
    s = 0
    for x in parts:
        s = s * 60 + x
    return s


# ---------- episode page ----------
class _Page(HTMLParser):
    """Turn an episode page into a flat list of events: (kind, text, href)."""

    BLOCK = {"h1", "h2", "h3", "h4", "p", "li", "blockquote", "a", "div", "span"}

    def __init__(self):
        super().__init__()
        self.events: list[tuple[str, str, str | None]] = []
        self._stack: list[tuple[str, str | None, list[str]]] = []
        self._quote = 0
        self._skip = 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style", "nav", "footer"):
            self._skip += 1
        if tag == "blockquote":
            self._quote += 1
        if tag in ("h1", "h2", "h3", "h4", "p", "a"):
            href = dict(attrs).get("href") if tag == "a" else None
            self._stack.append((tag, href, []))

    def handle_endtag(self, tag):
        if tag in ("script", "style", "nav", "footer"):
            self._skip = max(0, self._skip - 1)
        if tag == "blockquote":
            self._quote = max(0, self._quote - 1)
        for i in range(len(self._stack) - 1, -1, -1):
            if self._stack[i][0] == tag:
                t, href, buf = self._stack.pop(i)
                text = " ".join("".join(buf).split())
                if self._skip:
                    return
                kind = "quote" if (t == "p" and self._quote) else t
                self.events.append((kind, text, href))
                return

    def handle_data(self, data):
        for _, _, buf in self._stack:
            buf.append(data)


def parse_page(html_text: str, page_host: str = "dailychat.net") -> list[dict]:
    p = _Page()
    p.feed(html_text)
    stories: list[dict] = []
    cur = None
    in_sources = False
    last_label = ""
    for kind, text, href in p.events:
        if kind == "p" and "· story" in text.lower() and len(text) < 80:
            last_label = text
            continue
        if kind == "h2":
            cur = {"headline": text, "topic": _topic(last_label), "summary": "", "sources": []}
            stories.append(cur)
            in_sources, last_label = False, ""
            continue
        if cur is None:
            continue
        if kind in ("h3", "h4"):
            in_sources = text.strip().lower().startswith("source")
            continue
        if kind == "p" and not cur["summary"] and not in_sources and text:
            cur["summary"] = first_sentence(text)
        if kind == "a" and in_sources and href and href.startswith("http"):
            host = urlparse(href).hostname or ""
            if not host.endswith(page_host) and href not in cur["sources"]:
                cur["sources"].append(href)
    return [s for s in stories if s["headline"]]


def _topic(label: str) -> str:
    return label.split("·")[0].strip() if "·" in label else "News"


# ---------- cards ----------
def build(episodes: list[dict], pages: dict[str, str], days: int, today: str) -> dict:
    cards = []
    for ep in episodes[:days]:
        stories = parse_page(pages[ep["date"]]) if pages.get(ep["date"]) else []
        if not stories:  # page missing or unreadable: headlines from the feed, no summary
            stories = [{"headline": h, "topic": "News", "summary": "", "sources": []} for h in ep["headlines"]]
        for i, s in enumerate(stories, 1):
            cards.append({
                "id": f"{ep['date']}-{i}",
                "date": ep["date"],
                "topic": s["topic"],
                "kind": kind_of(f"{s['headline']} {s['topic']}"),
                "headline": s["headline"],
                "summary": s["summary"],
                "sources": s["sources"],
                "episode": ep["page"],
            })
    ep0 = next((e for e in episodes if e["date"] == today), episodes[0] if episodes else None)
    return {
        "generated_at": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "source": FEED_URL,
        "note": "Headlines and links from DailyChat. Short summaries. No article text, no images.",
        "episode_of_the_day": None if ep0 is None else {
            k: ep0[k] for k in ("date", "title", "page", "audio", "duration_s")
        },
        "cards": cards,
    }


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--feed-file", help="read the feed from a file, not the network")
    ap.add_argument("--page-dir", help="read episode pages from <dir>/<date>.html, not the network")
    ap.add_argument("--days", type=int, default=3, help="how many newest episodes to put on the wall (default 3)")
    ap.add_argument("--today", default=dt.date.today().isoformat())
    ap.add_argument("--out", default=str(Path(__file__).resolve().parent.parent / "data" / "cards.json"))
    a = ap.parse_args(argv)

    xml_text = Path(a.feed_file).read_text("utf-8") if a.feed_file else fetch(FEED_URL)
    episodes = parse_feed(xml_text)
    pages: dict[str, str] = {}
    for ep in episodes[: a.days]:
        try:
            if a.page_dir:
                f = Path(a.page_dir) / f"{ep['date']}.html"
                if f.exists():
                    pages[ep["date"]] = f.read_text("utf-8")
            else:
                pages[ep["date"]] = fetch(ep["page"])
        except OSError as e:
            print(f"warn: page {ep['date']}: {e}", file=sys.stderr)
    data = build(episodes, pages, a.days, a.today)
    n = len(data["cards"])
    with_src = sum(1 for c in data["cards"] if c["sources"])
    if n == 0:
        print(f"FAIL: 0 cards from {len(episodes)} episodes. Nothing written.", file=sys.stderr)
        return 1
    Path(a.out).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", "utf-8")
    ep = data["episode_of_the_day"]
    print(f"OK: {n} cards ({with_src} with source links) from {min(a.days, len(episodes))} of {len(episodes)} episodes; "
          f"episode of the day {ep['date'] if ep else 'none'}; wrote {a.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
