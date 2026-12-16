# News Wall submission checklist

Checked the [Devpost brief](https://pico-space-program.devpost.com/) and
[official rules, sections 1, 3–6](https://pico-space-program.devpost.com/rules)
on December 15, 2026. The rules page lists December 11 as its last update.

**Deadline — February 1, 2027, noon Pacific time.** The entrant or the team's
authorized representative must submit the entry. A saved draft is insufficient.

## Before submitting

- [ ] Confirm age, residence, team and other eligibility under section 3. Register
  through **Join hackathon** on Devpost, have an active PICO developer account
  and join the [required Discord](https://discord.gg/bCFgjmjKCr). The separate
  Space Program benefits portal is optional.
- [ ] Select **Best Unity Track Submission**. The rules place other engines
  such as Godot in this track. Describe News Wall as a new project if all app
  development took place during the contest period. Up to five entries are
  allowed per person, each substantially different.
- [ ] Use English throughout or supply English translations. Check rights for
  all materials. Avoid third-party branding, advertisements, identifiable
  non-entrants, and unlicensed footage or music. Keep source records and the
  development history privately in case the organizer requests evidence.

## Five items for Enter a Submission

1. **GitHub link** — include source, assets, build and run steps, and verify
   the license is visible in About. For a private repo grant read access to
   `@picospaceprogram-judge` by the deadline. Test access.
2. **Installable Android package (APK)** — attach the tested file to a GitHub
   release or supply a direct download link. Test the actual download.
3. **Testing instructions** — include the exact build, emulator version,
   installation, launch, controls and expected behavior. Confirm a clean
   install and a second launch. Access must be free and unrestricted.
4. **Public YouTube link** — keep the demo under 3 minutes. Capture the
   actual app on the official PICO emulator. The overview calls for emulator
   submissions while the rules also mention PICO hardware. Emulator footage
   satisfies both. A desktop preview is insufficient.
5. **Devpost form** — complete every field, including inspiration, build
   process, AI tools and model names with their roles, track, award categories,
   future plans, and any port or update details. Review and submit. Save a copy
   of the final submission and confirmation.

For Best Use of Agentic Workflow or Best Use of Frontier Models, also show and
explain the AI-assisted development workflow in the video. Do not claim tools
that were not used. Judges may rely solely on the text, images and video.
Viability is pass/fail. Innovation, spatial design, technical implementation
and presentation each account for 25%.

Keep the submitted repo and APK accessible and unchanged until winners are
announced, expected around February 25, 2027. Observe the modification rules
in section 5. Keep further development separate from the submitted repository.

## Draft description

**News Wall** brings five reported stories to a curved wall in virtual reality
on PICO. Pick a headline, listen to a short report or open the article
above its location on the globe. Save stories on the device and return to
them later. The whole edition works offline.

We wanted readers to see what a number in a headline means. In the
Federal Reserve story, a stack of coins represents the upper limit of the
target range. Split the stack into groups of four and switch between the
old and new rates. The extra quarter point becomes one visible coin.

We built the newsroom in Godot with OpenXR, generated the models from
geometry and checked the five reports against their original sources.
We used coding assistance for implementation and tests. We generated speech
with Gemini 3.8 Flash TTS using the Sulafat voice, checked the transcript
with local speech recognition and recorded the app in PICO Emulator 6.3.1.

The planned category is Best Unity Track Submission, using Godot.
Future work includes regional editions and translated reports.

**Before submitting**, complete the required tool and model disclosures
in the Devpost form. This draft leaves out the full list. The video shows
the app and does not document development workflows for optional AI awards.
