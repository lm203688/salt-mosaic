# Hidden Ones: The Salt Mosaic

Godot 4.8 game **Hidden Ones G18 — The Salt Mosaic**, a story-rich 8×8 mosaic puzzle mystery for iOS (iPhone/iPad): six chapters, 24 mosaic panels, four named characters, two endings.

November, 1906. A telegram from her old master brings mosaic restorer Iris Calloway across the causeway to Carrow Strand, a tidal island cut off twice a day. St. Meren's Abbey is dark, its undercroft is filling with the sea, and Orin Vale is gone. He left her one instruction: finish the floor. Each of the 24 panels is an eight-by-eight bed of sea-glass shards. Set the shards, lift full rows and columns as bands, read what the floor remembers with the ferryman Bram Corrow and the warden Sabine Harrow, and decide at 4:10 a.m. whether the nineteenth names — and the account of the sluice gate closed thirty-nine minutes too early in 1876 — should be read aloud or sealed again.

## Run locally

Requires Godot 4.8 (standard build). Open the folder in Godot or run headless:

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/test_rules.gd
godot --headless --fixed-fps 60 --path . -s res://tests/test_playthrough.gd
```

Screenshots (needs Xvfb on Linux):

```bash
xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
DECK_SHOT_DIR=$PWD/shots-tall xvfb-run -a -s "-screen 0 1320x2868x24" godot --path . --resolution 1320x2868 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
DECK_SHOT_DIR=$PWD/shots-ipad xvfb-run -a -s "-screen 0 2100x2800x24" godot --path . --resolution 2064x2752 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
python3 tools/make_store_shots.py shots-tall shots-ipad store
```

## How to play

- Each panel is an 8×8 mosaic bed. Three shards wait in the tray — the active piece and the next two. Tap an open socket to set the active shard; every square of the shard must land on an empty socket inside the grid. Shards do not rotate.
- Whenever a placement completes a full row or column, every full band lifts together, scatters into glass and counts as one band toward the panel's quota.
- Bands cleared on consecutive placements build a score combo multiplier. Combos only affect score — there is no timer, no move limit, no energy and no way to lose.
- **HINT** is free and unlimited: when the current position still matches the stored proof it shows the next proven placement with a golden ring and its landing squares; otherwise it picks a deterministic legal placement by row/column pressure. **UNDO** steps back one shard for free; **RESTART PANEL** resets the current panel from MENU.
- If the active shard has no legal placement, or the tray runs out before the band quota is met, the panel enters a recoverable stuck dialog that offers UNDO ONE SHARD or RESTART PANEL. Nothing is lost and nothing is penalised.
- 24 fixed queues are arranged in six chapters of four; proof sizes rise 9→24 shards and targets rise 3→8 bands. Every panel has a verified proof solution.
- Every fourth panel closes a chapter with a two-way story choice: READ (open) or SEAL. Four or more READ choices out of six give **READ THE TIDE**; otherwise **KEEP THE SEAL**.
- **CHARACTERS** introduces Iris Calloway, Bram Corrow, Sabine Harrow and Orin Vale, with a biography unlocking as each is met; **SETTINGS** offers Reduce Motion, High Contrast, Large Text and Sound.

## Project layout

- `scripts/data.gd` — content: six chapters, 24 panel names, per-panel dialogue/aftermath lines, cast, four character biographies, two endings and store copy.
- `scripts/level_data.gd` — generated fixed shape pool and 24 piece queues with proof solutions.
- `scripts/mosaic_state.gd` — pure RefCounted rules: 8×8 placement, simultaneous row/column clears, combo scoring, frozen completion states, stuck detection, deterministic hint/undo/restart, chapter choices, endings, serialization and sanitising.
- `scripts/meta_state.gd` — JSON local save: comfort settings, progress, met characters and endings.
- `scripts/board_view.gd` — interactive procedural mosaic bed: recessed sockets, bevelled glass tesserae, nearly-full warm pulses, ghost preview, golden hint ring, band flash, shard particles and deny flash.
- `scripts/tray_view.gd` — three-card shard tray (SET THIS SHARD / NEXT / AFTER).
- `scripts/backdrop_view.gd` / `scripts/crest_view.gd` — storm-night tidal island backdrop and the circular salt-mosaic crest.
- `scripts/scene_view.gd` — procedural drowned undercroft stage with three pointed arches, glowing salt wheel, swaying lanterns, water reflections and four paper-cut character portraits.
- `scripts/main.gd` — title, game, story overlays, chapter intros/outros, choices, ending, stuck recovery, settings, audio and pointer UI.
- `scripts/capture_shots.gd` — deterministic 16-shot capture lane for phone, tall iPhone and iPad.
- `tests/test_rules.gd` — 4,211 checks covering content, 24 shapes, clears, combos, placement/undo/restart, both stuck modes, hints, all 24 proof solutions, chapter boundaries, endings, save/load and corruption.
- `tests/test_playthrough.gd` — 841 checks driving the real Main scene through title, overlays, all 24 panels, both endings, restart, continue and settings.
- `tools/gen_levels.py` / `tools/gen_assets.py` / `tools/make_store_shots.py` — deterministic level generation, icon + 11 WAV sound synthesis, and App Store screenshot composition.

## Business shape

English only, iPhone/iPad, iOS 16+. One-time purchase at $3.99; no ads, in-app purchases, subscriptions, accounts or network. App Store availability excludes mainland China while keeping Hong Kong, Macao, Taiwan and the rest of the world. Progress stays on-device. Built with Xcode 27 / iOS 27 SDK.

## Pages

- Landing page: https://lm203688.github.io/salt-mosaic/
- Privacy: https://lm203688.github.io/salt-mosaic/privacy.html
- Support: https://lm203688.github.io/salt-mosaic/support.html
