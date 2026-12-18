# Game Design Document — Hidden Ones: The Salt Mosaic

## Concept

A single-player, offline, premium story puzzle for iPhone and iPad. The player is mosaic restorer Iris Calloway, completing 24 eight-by-eight mosaic panels inside St. Meren's Abbey on Carrow Strand during one tidal night in November 1906. The puzzle is a tension-free block-placement game: fixed polyomino shards arrive in a visible three-piece tray, are placed without rotation into an 8×8 grid, and clear every full row or column as a "band." Each panel carries a piece of a six-chapter mystery about the 1876 Low Carrow flood, a sluice gate closed thirty-nine minutes too early, nineteen drowned villagers and a brass plaque that records only seven names.

**Tagline:** Every shard remembers.

## Core rules

- Board: 8×8, 64 sockets; 0 means empty, otherwise 1..N identifies the placed shard index.
- Piece set: 24 distinct connected polyomino shapes in a fixed global pool — single cell (`dot`), dominoes, straight and L triominoes, square/tetromino/L/T/S tetrominoes, and straight five-cell shards. Shapes are fixed; pieces never rotate.
- Queue: every panel is a fixed, pre-generated sequence of 9–24 shapes across six chapters. The tray shows the active shard plus the next two (`SET THIS SHARD` / `NEXT` / `AFTER`), so the next decisions are always legible.
- Placement: tap an open socket to set the active shard with its anchor cell at that socket. Every cell must be inside the grid and empty; otherwise the tap is free and flashes the socket red.
- Band clear: after a legal placement, find every full row and every full column simultaneously; clear all cells in their union. Each cleared row or column counts as one band, even when cleared together.
- Goal: reach the panel's band quota (`target_lines`). Bands cleared on consecutive placements increase the score combo multiplier (`combo` resets after a quiet placement); combo affects score only and is never a completion requirement.
- Recoverable stuck: if the current shard has no legal anchor (`no_room`), or the queue is spent without reaching the quota (`out_of_shards`), the state reports `stuck` with a reason and offers free UNDO ONE SHARD or RESTART PANEL. There is no fail screen and no penalty.
- Hint: free and unlimited. If the current queue and board still match the stored proof prefix, HINT returns the proof's next anchor and landing cells (golden ring). If the player has deviated, a deterministic greedy fallback rates every legal anchor by row/column fill pressure and bands cleared. UNDO rewinds exactly one placement; RESTART PANEL restores the panel cleanly.
- Chapter choices: every fourth panel sets `chapter_complete` and offers two mutually exclusive keys: `open` (READ the floor) or `seal` (LOCK / KEEP). Four or more `open` choices out of six yields **READ THE TIDE**; otherwise **KEEP THE SEAL**. Completed chapters and endings freeze further placement.
- Level content: 24 fixed panels in six chapters. Pieces per chapter are `[9, 12, 15, 18, 21, 24]`; targets are `[3, 4, 5, 6, 7, 8]`. `tools/gen_levels.py` (seed `20261219`, beam width 70, shape quotas) guarantees a proof solution that reaches the quota with `lines_cleared == target` before the queue is spent; several panels reach quota on the second-to-last shard, leaving one spare shard as forgiveness margin.

## Story, cast and chapters

November 1906. Iris Calloway, 29, is a mosaic conservator summoned by telegram from her teacher Orin Vale to St. Meren's Abbey on Carrow Strand. The tide has breached the undercroft; Orin is missing. As Iris restores each panel, glass tesserae reveal a second design hidden beneath the salt: 19 sockets where the abbey's brass plaque records only 7 names.

- **Iris Calloway** — mosaic conservator, Elias's daughter. Steady-handed, short of sleep; she reads broken floors like letters. Her father Elias was the abbey mason — and the man who cut the sluice chain.
- **Bram Corrow** — ferryman, 44, Jory's older brother. He has rowed the causeway through every storm since he was twelve, and kept the list of everyone the tide took. Jory died at fourteen ringing the church bell.
- **Sabine Harrow** — Warden of St. Meren's, daughter of Abbot Aldous Harrow. She was twelve when her father had the false plaque cut; she keeps the abbey and its forty dependent families afloat without asking what the floor remembers.
- **Orin Vale** — pavement master, Iris's mentor. Vanished into the undercroft three nights ago — not to expose Sabine, but to finish a record he believed only Iris could read.

Chapters and choices:
1. **The Causeway** — twenty-four panels, the ferryman's lantern, the first panel under salt. Choice: READ THE FLOOR or LOCK THE GATE.
2. **The Salt Undercroft** — a flooded lower church, a second design: nineteen narrow sockets, not seven. Choice: READ or SEAL.
3. **The Abbot's Parlour** — a father's tide table, a missing ledger, family stakes. Choice: READ or SEAL.
4. **The Drowned Choir** — Jory's bell, nineteen chairs, why a fourteen-year-old stayed behind. Choice: READ or SEAL.
5. **The Sluice Gate** — the wheel room, a cut chain, Orin's trowel and the order given thirty-nine minutes early. Choice: READ or SEAL.
6. **The Salt Mosaic** — the twenty-fourth panel, the names in glass, 4:10 a.m. Choice: READ or SEAL.

Endings:
- **READ THE TIDE** — "The tide takes the seal. The names stay." Iris lifts the last band and reads nineteen names; Bram rings the tide bell three times; the diocese suspends the sale; Orin returns alive with the missing ledger; Iris sets a new band of plain white salt glass carrying every name.
- **KEEP THE SEAL** — "The floor holds. The letters wait." Iris sets the final band back with fresh mortar, the abbey keeps its roof, stipend and forty families; Orin stays hidden; Sabine signs the deferral without triumph; Iris leaves a copy of the names behind the sacristy candlestick and boards the causeway as the tide returns.

## Visual and audio design

- 360×640 logical canvas, stretch `canvas_items`/`expand`, portrait only; verified at 720×1280, 1320×2868 and 2064×2752 with a max content width of 452 logical pixels on iPad.
- **SceneView** (136 logical px tall): a procedural flooded undercroft — three pointed arches, a central salt-wheel rose glowing with coloured glass, two swaying lanterns, pier bases, animated water reflections, a worktable with loose tesserae and drifting salt motes.
- **Four distinct procedural paper-cut portraits** drawn in SceneView: Iris (copper hair, side braid, storm collar, trowel brooch and satchel strap), Bram (wool cap, layered grey beard, oilskin toggle, lantern scar), Sabine (silver-streaked chignon, high wine collar, jet-and-gold brooch, drop earring), Orin (swept white hair, round brass spectacles, slate cravat, hanging brass loupe). The active speaker receives a glowing halo rim.
- **BoardView**: recessed sockets with corner ticks, bevelled glass tesserae with specular highlights and inner frames, chapter-specific palettes, warm pulse on empty cells of nearly-full rows/columns, ghost preview of the active shard, golden hint ring on landing cells, glowing white band sweep plus drifting mosaic-diamond particles on clear, scale-pop on placement, red deny flash on invalid taps.
- **TrayView**: three framed cards with the active shard enlarged and highlighted.
- **Backdrop**: storm-night island sky gradient, rain, sea horizon, headland silhouettes with abbey tower, breathing lightning glow; chapter-tinted.
- **Audio**: 11 locally synthesised WAV cues — looping storm drone (12 s seamless, integer-period sines + periodic noise), set, clear, combo, hint, undo, deny, open, seal, chime, click.
- **Comfort settings**: Reduce Motion (shorter/none of the pulsing and particle motion), High Contrast (stronger outlines), Large Text (scaled fonts), Sound. All offline.
- **Icon**: 1024 px night-sea pointed arch framing the coloured salt-mosaic wheel, with a single missing gold tile scattering into shards; wordmark `HIDDEN ONES / THE SALT MOSAIC / EVERY SHARD REMEMBERS`.

## Level design and applied-psychology loop

The structural reference is the fastest-growing casual block-placement family (Block Blast / Block Jam style): an 8×8 grid, a three-piece preview tray, no rotation, simultaneous row/column clears and an explicit no-fail promise. The premium Hidden Ones edition keeps that instant, readable decision loop and adds narrative meaning, visual feedback and autonomy instead of ads, energy or streak pressure.

| Design lever | Applied principle | Implementation |
|---|---|---|
| Instant readability | Cognitive load / recognition over recall | Three-piece tray, no rotation, 24 standard shapes, open board with no hidden locks. |
| First-session competence | Goal gradient + fast first win | Chapter I begins at 3 bands from 9 shards; the first clear is reachable in four placements. |
| Progress visibility | Endowed progress / goal-gradient | 24 panels, six chapters, per-panel band pips, chapter progress counter and `Panel xx/24` header from the first second. |
| Near-completion pull | Zeigarnik effect | Empty sockets in a row or column that is one or two cells from completion carry a subtle warm pulse; band pips pulse on the next unfilled slot. |
| Reward every move | Immediate feedback | Placement pop, set sound, clear flash band, drifting glass shards, clear sound, combo toast and one deterministic aftermath sentence per panel. |
| Meaningful surprise | Variable, sincere reward (not loot boxes) | Each completed panel grants an authored aftermath line; each new character adds a biography to the CHARACTERS ledger; two full endings. |
| Autonomy and competence | Self-determination theory | Unlimited free HINT, UNDO and RESTART; no timer, energy or move limit; recoverable stuck instead of loss; combo affects score only. |
| Peak-end experience | Peak-end rule | Each chapter closes with a strong decision scene, an outro and a new visual palette/scene tint; the final chapter ends in a full-screen climax and ending. |
| Chapter rhythm | Narratively driven tension/release | Puzzle panels build tension; chapter endings release through dialogue and a moral choice that changes the ending threshold. |
| Ethical retention | No dark patterns | No paid hints, no energy refills, no daily streak guilt, no random rewards, no push notifications, no ads. |

## UX flow

Title (icon, CTA, How to Play, Characters, Settings) → chapter intro → game screen with story scene + dialogue strip + goal strip + board + tray + free info line → panel restored overlay (stats, aftermath line, next panel) → after every fourth panel choice overlay → chapter outro → next chapter intro or ending overlay → title. MENU offers Resume, Restart This Panel, Restart Chapter, Characters, Settings, How to Play and Return to Title. Progress auto-saves to local JSON after each placement and choice; corrupt payloads sanitise to safe defaults without console noise.

## Technical architecture

- Godot 4.8, GL Compatibility renderer, iOS export preset, bundle `com.lixing.hiddenones.saltmosaic`, min iOS 16.0, team `98KA35Y747`; archived with Xcode 27 / iOS 27 SDK.
- `scripts/mosaic_state.gd` is pure RefCounted logic; `scripts/main.gd` is the single UI flow; backdrop, crest, scene, board and tray views are self-contained Controls.
- `tests/test_rules.gd`: 4,211 checks, 0 failures. `tests/test_playthrough.gd`: 841 checks, 0 failures.
- CI installs Godot 4.8, runs import, both test suites, captures 16 shots at 720×1280, 1320×2868 and 2064×2752, composes 6 iPhone + 6 iPad store screenshots and uploads artifact `salt-mosaic-shots`.
- Level generator: `tools/gen_levels.py` deterministic (seed 20261219, beam 70); assets: `tools/gen_assets.py` produces the icon and 11 WAV files with Python stdlib + Pillow + numpy.

## App Store release shape

- Name: Hidden Ones: The Salt Mosaic; subtitle: A story-rich mosaic mystery; category Games; price $3.99; App Store availability 174 territories excluding mainland China; no ads/IAP/subscriptions; English only; offline; privacy "Data Not Collected"; archive via Xcode 27 / iOS 27 SDK.
