# Showing News Wall in VR

Reviewed December 15, 2026. The first cut showed the wall from a mostly fixed
viewpoint. A small dot alone made it difficult to tell how the user selected
a story. The strongest change is to show the input, the contact point and
the resulting motion in the same shot.

## Public PICO Space Program projects

I checked the README and MIT license of each project. The project authors
identify their work with the PICO Space Program. I did not verify Devpost
acceptance, prize status or a running build. No code or assets were copied.

| Project | What the author documents | Decision for News Wall |
| --- | --- | --- |
| [Hurricane Atlas XR](https://github.com/oARcle-io/hurricane-atlas-xr) | The height of a storm track encodes wind speed. Picking a track reduces the visibility of other tracks. | Keep the quarter-point coins countable. Let the active story stand out from the shelves. |
| [Sticky Fingers](https://github.com/MoHaulik/sticky-fingers-pico) | The user moves eggs with hand input. Its README still lists emulator verification as pending. | Show the actual input device in the shot and mark the point of contact. |
| [The Room That Remembers You](https://github.com/rytjy/room-that-remembers) | Memories are tied to specific positions in the room. | Keep the wall stationary and preserve the positions of shelves that were not selected. |
| [Spatial Command Deck](https://github.com/yuli3/spatial-command-deck) | A central 3D workflow sits between two panels. In the [opening seconds](https://www.youtube.com/watch?v=DMFOd94_M5k&t=1s), the bedroom behind them establishes scale. | Keep the edges of the room in frame while moving around the taxi. |

## PICO on YouTube

I viewed selected moments with the YouTube player muted. Times are approximate.

- [PICO XR, PICO Emulator, 2:22–3:05](https://www.youtube.com/watch?v=_3cWshyFhCw&t=142s) shows the emulator room and a diagram of the two controllers. Identify the platform early and show how a press affects an object.
- [PICO XR, Welcome Space, 16:10](https://www.youtube.com/watch?v=bj4j3f16fpM&t=970s) shows a cube turned in front of the room and furniture browser. Keep a fixed background when showing a lifted object.
- [PICO Developer, Interaction Sample, 1:29](https://www.youtube.com/watch?v=vs5ZW4lo_7M&t=89s) shows hands and a pointing line with menus in a room. Make the path from the user to the selected object easy to follow.

The [contest rules](https://pico-space-program.devpost.com/rules) require real
PICO or official emulator footage. All footage in the walkthrough comes from
our own app running in PICO Emulator. The reference videos are for research only.
