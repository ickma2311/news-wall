# News Wall

Read or listen to a five-story world briefing in virtual reality on PICO.
The **15 December 2026** edition opens in Seoul. Four headlines sit on
shelves around the globe. Choose any headline to bring its report forward,
save it for later or explore the story in 3D.

![News Wall running on PICO Emulator 6.3.1](docs/news-wall.png)

## Run on PICO

Install the NewsWall.apk Android package on the [official PICO emulator](https://developer.picoxr.com/document/pico-unreal-quickstart/pico-emulator/).
Use controller mode and launch **News Wall**. If the system home menu remains
over the app, close the menu using its round × button.

For one fresh emulator connected to Android Debug Bridge (adb), use

```sh
adb wait-for-device
adb install build/NewsWall.apk
adb shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n com.chaoma.newswall/com.godot.game.GodotAppLauncher
```

The visible controller and light beam show where you are pointing. The end
ring pulses when you press the trigger. A handheld input uses its OpenXR
aim pose. When the emulator casts the ray from eye level, the app shows a
virtual controller below the eye and keeps the original ray for selection.

## Read the edition

1. Select **Read** or the headline for three lines of reporting. The scene
   moves down so the text stays clear. Select **Close** to fold the story.
2. **Listen** plays the selected report. Pause or resume it on the same
   control. The line under the controls shows playback progress. Selecting a
   different story stops the recording.
3. Select a shelf, a globe pin or **Next**. The previous story moves to the
   open shelf. Drag the globe to see other locations. The circular arrow
   restores the current view. The sound icon mutes audio.
4. Select the bookmark to save a story on this device. Select **Saved** to
   open saved stories in edition order. Reopen the app to check that the
   list persists. Select the bookmark again to remove a story.
5. **3D** opens controls for the current illustration. Drag the model to turn
   it. Choose **Lift** or tap the central object to inspect it, then **Drop**
   to return it. Holding the grip over the model moves it with the controller
   until release. **News** returns to the reading controls.

The edition runs offline without sign-in. Each illustration explains the
report. Vehicle designs, ball paths and facility layouts are illustrative.
See the [five reports, transcripts and original sources](docs/edition.md).

| Section | Story | Explore in 3D |
| --- | --- | --- |
| Transport | Seoul offers free robotaxi rides | Select **Drive** to follow a pickup and **Doors** to close the car. |
| Sports | Sydney beats Auckland 1–0 | Choose **Slow**, then **Replay** for the deflection in the 63rd minute. |
| Music | ‘Crushed’ tops the UK vinyl singles chart | **Play** and **Side B** switch between two original instrumental loops. No chart recordings are included. |
| Finance | The Fed raises rates a quarter point | **Before** and **After** compare target ranges. **Split** groups the coins. Each coin adds 0.25 percentage points to the upper limit. |
| Technology | Microsoft opens Taiwan North | **Link** connects data centers. **Inside** lifts the roofs so you can see the server racks. |

## Verification

Tested with Godot 4.8 stable, OpenXR and PICO Emulator 6.3.1 on an Apple M4 Max
Mac. The local smoke test covers 180 checks, including selection, reading, bookmarks,
playback, controller poses, lift clearance and all five story states.
The exporter reported an editor settings error during shutdown. The signed
debug package passed signature verification, installed and ran. The controller walkthrough
used PICO Emulator. Grip and pose behavior also have automated coverage.
No physical headset was used.

## Preview and verify on desktop

Install [Godot 4.8 stable](https://github.com/godotengine/godot/releases/tag/4.8-stable).
Use the standard editor. Run these commands from the repository root, with
`godot` pointing to the engine executable.

```sh
godot --headless --xr-mode off --import
godot --xr-mode off
godot --headless --xr-mode off --script tests/smoke.gd
```

Click or drag with the mouse. Hold the right button to move the object. Use
1–5 or the arrow keys to pick a story, Space and D for its actions, L to lift
or drop, I to read, P to listen, B to bookmark, E for 3D, M for sound and
R to reset. Create `build/` and
run `godot --xr-mode off --script tests/capture.gd` for desktop review frames.

## Build the Android package

Use Godot 4.8 stable with matching export templates, Java 17 and the Android
software development kit. Install Android platform 36, build tools 36.1.0 and
platform tools. Set the Java and Android paths in Godot under **Editor Settings
→ Export → Android**. Install the pinned [OpenXR Vendors plugin](https://github.com/GodotVR/godot_openxr_vendors/releases/tag/5.2.1-stable)
with the script below. It requires curl, shasum and unzip.

```sh
sh tools/get-vendors.sh
mkdir -p build
godot --headless --xr-mode off --import
godot --headless --xr-mode off --install-android-build-template --export-debug PICO build/NewsWall.apk
```

Use the template installation flag for the first export only. The PICO preset
selects the vendor plugin, OpenXR, Gradle and 64-bit ARM. The command disables
XR in the build process. The Android project enables it at launch.

## Change a story

[The edition](data/edition.json) contains one foreground story and four
shelf stories. To replace a story, update its text, coordinates, source and
actions. Keep the date of the edition in sync with the stories. Replace the
associated narration in `assets/report_<scene>.ogg` and update the transcript.
Use a non-looping Ogg Vorbis recording. The story order controls **Next**.
Slot 0 is the lead. Slots −1 and −2 are the left shelves, 1 and 2 the right.

Each scene extends [the model base](scenes/sculpt.gd). Parent the
liftable pieces under `subject`. Register new models and their inspection
bounds in [island.gd](scenes/island.gd). Run the tests and verify the
controls before recording.

## Credits and entry materials

- [MIT license](LICENSE) for this project. The models are generated in code.
  The two original music loops ship as Ogg Vorbis audio. To recreate them
  with FFmpeg installed, run `godot --headless --xr-mode off --script tools/loops.gd`
  from the root. Import the project again after regeneration.
- [Godot and third-party notices](https://godotengine.org/license/) and
  [OpenXR Vendors](https://github.com/GodotVR/godot_openxr_vendors) cover engine components.
- Space Grotesk is bundled under the [SIL Open Font License](assets/type/OFL.txt).
- [Natural Earth](https://www.naturalearthdata.com/downloads/110m-physical-vectors/110m-land/)
  public-domain land polygons power the globe. To regenerate the bundled
  geographic mask, run `node tools/land.mjs path/to/ne_110m_land.geojson`.
- See the [entry checklist and draft](docs/submission.md) and [recording plan](docs/demo.md).
- [Research notes](docs/research.md) link the four open-source projects and four YouTube examples used for design review.
