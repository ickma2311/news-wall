# news-wall

News Wall: the day's AI and chip news as a spatial wall on PICO, with the DailyChat podcast and AI follow-up
questions (PICO Space Program entry 2, Android track).

## What it does
Everything is 3D. The app opens straight into a 3D space around you. There is no flat window.
- **All news, by default.** Every story is a card on a ring around you, in 3 rows. Newest cards are in front.
  Blue cards are AI news. Orange cards are chip news. The title and filters are above the ring.
  The episode of the day is below it.
- **Filter in 3D.** Select All, AI or Chips. The other cards move back and fade.
- **Dive into a story.** Select a card. The wall moves back, and the story comes to you as a big panel with the
  headline and a short summary. Panels open around it:
  - left: "Back to the wall" and the DailyChat episode player,
  - right: the source links and the DailyChat episode page (they open in the browser),
  - below: "Ask AI" with 3 preset questions, your own question, and the answer.
- **Back.** Select "Back to the wall" (web: also Esc). The story flies back into its place on the wall.

## Parts
| Part | Path | What it is |
|---|---|---|
| PICO app (hackathon entry) | `android/` | Kotlin app with the PICO Spatial SDK 6.3.4 for PICO OS 6 and the PICO emulator. Opens in a Stage (3D space) |
| AI service | `server/ask_server.py` | Answers follow-up questions with Claude. The key stays on this server |
| Card data | `data/cards.json`, `tools/build_cards.py` | One card file for the app and the web prototype |
| Web 3D twin | `index.html`, `app.js`, `xr.js` | The same 3D flow in a browser: WebXR on a headset, mouse-look 3D view on a desktop |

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
Open "News Wall" in the emulator. The app opens in a 3D space. Testing steps for judges:
1. 21 or more story cards fly out and make a ring around you. Turn your head: cards are on your left and right too.
   The title panel above the ring says how many stories there are and which episode is the episode of the day.
2. Select "Chips" on the title panel. AI cards move back and fade. Select "All" to bring them back.
3. Select a card. The wall moves back. The story comes to you as a big panel with the headline and a summary.
   The "Sources" panel is on your right. The episode panel is on your left. "Ask AI" is below the story.
4. Select "Why does this matter?". The answer shows in the "Ask AI" panel.
   Without the AI service, the answer starts with "[Offline mode, no AI]".
5. Select "▶ Play" on the left panel. The DailyChat episode plays.
6. Select a source link. It opens in the browser.
7. Select "← Back to the wall". The story flies back into the wall.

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
On a desktop, the page opens in the 3D view (drag to look around, click to select). `?view=2d` opens the flat list.
The 3D view loads three.js 0.187.0 from jsDelivr, so it needs internet access.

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
| `index.html`, `style.css`, `app.js` | Page shell, data, AI requests, podcast; opens the 3D view by default |
| `xr.js` | The 3D scene (three.js): wall, filters, dive, sources, podcast, AI panels. WebXR or desktop |
| `android/app/src/main/java/.../ui/WallStage.kt` | Native 3D scene: panels on entities in the Stage, smooth moves each frame |
| `android/app/src/main/java/.../ui/Layout3D.kt` | 3D layout math (ring, dive), with unit tests |
| `data/cards.json` | Cards and the episode of the day |
| `tools/build_cards.py` | Feed to cards |
| `server/ask_server.py` | Serves the page and `POST /api/ask` |
| `tests/` | Parser tests and fixtures |
| `android/` | PICO Spatial SDK app |
| `.github/workflows/build.yml` | Tests and APK build |

## Not done yet
- The PICO app is not yet run on the PICO emulator or a headset. CI builds it and runs its unit tests.
  The panel sizes and heights in `Layout3D.kt` assume that the Stage origin is the floor under the user.
  Check them on the emulator first.
- The web 3D twin was checked only in the desktop 3D view (same scene, mouse as pointer), not on a headset.
- The page parser in `build_cards.py` is tested on a fixture that copies the episode page layout. It is not yet
  tested on the live HTML.
- No voice input for your own question in immersive mode. The 3 preset questions work there.
