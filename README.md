# news-wall

News Wall: the day's AI and chip news as a spatial wall on PICO, with the DailyChat podcast and AI follow-up
questions (PICO Space Program entry 2, Android track).

## What it does
- Shows the news as a wall of cards. Newest cards come first.
- Tap a card: you see the headline, a short summary and the source links.
- Play the DailyChat episode of the day (the newest episode when there is none for today).
- Ask an AI follow-up question about a card: 3 preset questions, or type your own.
- Filter the wall: All, AI, Chips.

## Parts
| Part | Path | What it is |
|---|---|---|
| PICO app (hackathon entry) | `android/` | Kotlin app with the PICO Spatial SDK 6.3.4 for PICO OS 6 and the PICO emulator |
| AI service | `server/ask_server.py` | Answers follow-up questions with Claude. The key stays on this server |
| Card data | `data/cards.json`, `tools/build_cards.py` | One card file for the app and the web prototype |
| Web prototype | `index.html`, `app.js`, `xr.js` | The first prototype: flat wall, WebXR wall, desktop 3D preview |

## PICO app: build, install, test
Get the APK from the latest GitHub Actions run of `build` (artifact `news-wall-debug-apk`), or build it:
```bash
cd android
./gradlew assembleDebug        # needs JDK 17 and the Android SDK (API 35)
# APK: android/app/build/outputs/apk/debug/app-debug.apk
```
The Spatial SDK comes from `https://artifact.bytedance.com/repository/Volcengine` (set in `settings.gradle.kts`).

Install and run on the PICO emulator:
```bash
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
python3 server/ask_server.py      # on the same computer, for real AI answers (see below)
```
Open "News Wall" in the emulator. Testing steps for judges:
1. The wall shows 21 or more cards. The status line says how many and which episode is the episode of the day.
2. Select "Chips". Only chip and hardware cards stay.
3. Select a card. The panel shows the headline, a summary and source links. Select a source to open it.
4. Select "Why does this matter?". An answer shows under the question.
   Without the AI service, the answer starts with "[Offline mode, no AI]".
5. Select "Play episode". The DailyChat episode plays.

The app reaches the AI service at `http://10.0.2.2:8000/api/ask` (the host computer, seen from the emulator).
Build with `-PaskUrl=https://<your service>/api/ask` to use another address.

## Content rule
The wall shows only headlines, short summaries and links. It never copies article text or images from news sites.
- Headlines come from DailyChat.
- Summaries are one short sentence (at most 220 characters).
- Each card links to the original sources and to the DailyChat episode page.

## Web prototype and AI service: run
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

### Web prototype on a PICO headset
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
(cd android && ./gradlew testDebugUnitTest)
```
GitHub Actions runs both on each push and builds the APK.

## Files
| Path | What |
|---|---|
| `index.html`, `style.css`, `app.js` | Flat wall, card panel, podcast, AI questions |
| `xr.js` | Immersive WebXR wall (three.js), loaded only when you enter it |
| `data/cards.json` | Cards and the episode of the day |
| `tools/build_cards.py` | Feed to cards |
| `server/ask_server.py` | Serves the page and `POST /api/ask` |
| `tests/` | Parser tests and fixtures |
| `android/` | PICO Spatial SDK app |
| `.github/workflows/build.yml` | Tests and APK build |

## Not done yet
- The PICO app is not yet run on the PICO emulator. CI only builds it.
- The PICO app shows the wall in one window. Cards around the user in a full space (Stage) are next.
- Not tested on a PICO headset. The immersive scene was checked only in the desktop 3D preview (same scene, mouse as pointer).
- The page parser in `build_cards.py` is tested on a fixture that copies the episode page layout. It is not yet
  tested on the live HTML.
- No voice input for your own question in immersive mode. The 3 preset questions work there.
