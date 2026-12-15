# news-wall

News Wall: the day's AI and chip news as a spatial wall on PICO, with the DailyChat podcast and AI follow-up
questions (PICO Space Program entry 2).

## What it does
- Shows the news as a wall of cards around the user. Newest cards are in front, older cards go to the right and left.
- Tap a card: you see the headline, a short summary and the source links.
- Play the DailyChat episode of the day (the newest episode when there is none for today).
- Ask an AI follow-up question about a card: 3 preset questions, or type your own (flat mode).
- Filter the wall: All, AI, Chips.

Two modes, one page:

| Mode | Where | How you use it |
|---|---|---|
| Flat | Any browser, also a PICO browser window | Drag, swipe or ← → to turn the wall. Click a card. |
| 3D preview | Any desktop browser with WebGL | "3D preview": the immersive scene in the window. Drag to look, click a card, Esc to leave. |
| Immersive | PICO OS 6 browser (WebXR), any WebXR headset | "Enter passthrough wall" (or "Enter VR wall"). Point with a controller ray or a hand pinch. |

## Content rule
The wall shows only headlines, short summaries and links. It never copies article text or images from news sites.
- Headlines come from DailyChat.
- Summaries are one short sentence (at most 220 characters).
- Each card links to the original sources and to the DailyChat episode page.

## Run it
```bash
python3 server/ask_server.py            # page on http://localhost:8000, uses data/cards.json
python3 server/ask_server.py --refresh  # first rebuilds data/cards.json from the live feed
```
The AI follow-up needs the Anthropic SDK and a sign-in, on your own machine:
```bash
pip install anthropic
ant auth login   # or set ANTHROPIC_API_KEY in your shell
```
The key stays in the server process. The page never sees it. Without a sign-in, the page works and the AI box
says that the AI service is off. For a demo with no sign-in, `--offline` answers with the card's own text and the
label "[Offline mode, no AI]". Model: `claude-opus-5-5` (change with `--model`), low effort, at most about 80 words.

### On the PICO headset
WebXR needs a secure page: HTTPS or `localhost`. With the headset on USB:
```bash
adb reverse tcp:8000 tcp:8000
```
Then open `http://localhost:8000` in the PICO browser and select "Enter passthrough wall".
The immersive mode loads three.js 0.187.0 from jsDelivr, so the headset needs internet access.

## Data
`tools/build_cards.py` reads the public feed `https://dailychat.net/feeds/en.xml` and the newest episode pages
(default 3), and writes `data/cards.json`. Standard library only.
```bash
python3 tools/build_cards.py --days 3
```
- Stories, topics, summaries and source links come from the episode pages.
- If a page is missing, the cards use the feed headlines only (no summary, links on the episode page).
- 0 cards is a failure: the script writes nothing and exits with code 1.

`data/cards.json` in git is a sample of 21 cards (episodes 2026-10-05 to 2026-10-13), made by hand on 2026-12-15.

## Test
```bash
python3 -m unittest discover tests     # feed and page parser, offline fixtures
```

## Files
| Path | What |
|---|---|
| `index.html`, `style.css`, `app.js` | Flat wall, card panel, podcast, AI questions |
| `xr.js` | Immersive WebXR wall (three.js), loaded only when you enter it |
| `data/cards.json` | Cards and the episode of the day |
| `tools/build_cards.py` | Feed to cards |
| `server/ask_server.py` | Serves the page and `POST /api/ask` |
| `tests/` | Parser tests and fixtures |

## Not done yet
- Not tested on a PICO headset. The immersive scene was checked only in the desktop 3D preview (same scene, mouse as pointer).
- The page parser in `build_cards.py` is tested on a fixture that copies the episode page layout. It is not yet
  tested on the live HTML.
- No voice input for your own question in immersive mode. The 3 preset questions work there.
