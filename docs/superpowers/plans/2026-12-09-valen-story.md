# Valen's Story Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Valen plays as a full lead: his own opening (The Breach), his line in all 22 shared scenes, his epilogue, and a hero pick at New Game.

**Architecture:** Story text is data (`data/story/chapter*.json`): each shared scene gains a `valen` branch spliced into its
lead chain. His route becomes real in `data/index.json`, so `GameScene.PREVIEW_LEADS` drops him and the generic save,
story and progression paths take over. The New Game flow gains a second screen that opens only for a faction with more
than one lead.

**Tech Stack:** Godot 4.7.2, statically typed GDScript, headless SceneTree tests.

**Spec:** `docs/superpowers/specs/2026-12-09-valen-story-design.md` (approved, DEC-026).

**Branch:** `feat/valen-story`, stacked on `feat/valen-kit` (PR #6). Its PR targets `feat/valen-kit` until #6 merges.

## Global Constraints

- Every line exactly as in the spec (DEC-026: "every line is approved as drafted"), speaker in capitals.
- The old leads' scenes must show the same lines as before: `tests/test_story.gd` (Swift golden) stays green with no change to `tests/golden/story.json`.
- `Story.Library.problems()` must stay equal to the golden list: every `requires` line needs an `otherwise`.
- The sim is untouched. The 64 Swift and 42 Godot replays (`--pilot`) do not move.
- Commands: `G=~/Downloads/Godot.app/Contents/MacOS/Godot`; suite `GODOT=$G tools/run_tests.sh`; levels `$G --headless --path . -s tests/test_levels.gd`. Wrap single test runs in `timeout`.

## Review Focus

1. A save from before this change with `lead = seraphine` loads unchanged; nothing about Seraphine's route moves.
2. Back from the hero pick returns to the faction pick, not the title; Escape does the same.
3. `--lead valen` on the command line now saves and plays scenes, like any lead (it was a silent preview).
4. A Valen run that reaches Chapter 4 never shows a Nimue line (the fallback trap in `approach.arrive`, `heart.end`, `engine.epilogue`).
5. The keyboard shortcuts 1-3 on the faction pick still pick the same factions.

---

### Task 1: His lines in the 22 shared scenes

**Files:**
- Modify: `data/story/chapter1.json`, `chapter2.json`, `chapter3.json`, `chapter4.json`
- Test: `tests/test_story.gd`

**Interfaces:**
- Produces: line ids `valen` (plus `valen2`, `valen3` where a scene has follow-on lines) in each shared scene; flag `lead: valen` selects them.

- [ ] **Step 1: Write the failing test.** In `tests/test_story.gd`, add `_valen_scenes(lib) -> int`, called from `_port_scenes`. For each of the 22 scenes and each of `orion: trusted|watched`, run with `{"lead": "valen", "orion": choice}` (policy 0) and compare the shown `SPEAKER|text` lines to a table copied from the spec. Include the shared lines that follow his (Orion's trusted/watched answers, the Cinder King's "price" line, the Last Oracle's two lines, the VOICE lines, the Sworn pair). Also extend the Chapter 4 `first`/`answer`/`epilogue` tables with `valen` (epilogue Orion lines: trusted "ORION|Ask me first. I know most of them.", watched "ORION|Ask, then strike. That is already more than you gave me."). Add a check that no line shown to `lead: valen` has speaker `NIMUE`, `SERAPHINE` or `CAELEN`.
- [ ] **Step 2: Run, expect failure.** `timeout 120 $G --headless --path . -s tests/test_story.gd` → mismatches on every Valen scene.
- [ ] **Step 3: Splice the branch.** In every scene, put Valen's line between Seraphine's and Nimue's: `seraphine.otherwise = "valen"`, `valen.requires = {"lead": "valen"}`, `valen.otherwise = <what seraphine.otherwise was>`, `valen.next = <what seraphine.next is>` (so he joins the same shared tail). This leaves Nimue's unconditioned fallback in Chapter 4 alone and adds no `problems()`. Follow-ons: `market.arrive` valen → valen2 (ORION); `roofs.arrive` valen is ORION, then valen2 VALEN; `vault.wake` valen is CINDER KING → valen2 VALEN → `price`; `engine.epilogue` valen → `valen_trusted` (requires `orion: trusted`, otherwise `valen_watched`).
- [ ] **Step 4: Run, expect pass.** Same command → `0 mismatched`.
- [ ] **Step 5: Commit** `data/story tests/test_story.gd` — "Valen's lines in the 22 shared scenes (DEC-026)".

### Task 2: The Breach, his route, and no longer a preview

**Files:**
- Create: `data/levels/breach.json`
- Modify: `data/story/chapter1.json` (scenes `breach.arrive`, `breach.orion`), `data/index.json` (`levels`, each chapter's `route.valen`, `factions`), `game/game_scene.gd` (`PREVIEW_LEADS`)
- Test: `tests/test_valen.gd`, `tests/test_story.gd`, `tests/test_flow.gd`

**Interfaces:**
- Produces: `GameScene.route("valen")` = `["breach"]` + Seraphine's route without `sun_gauges`; `GameScene.PREVIEW_LEADS == {}` (kept as an empty typed const so later heroes can use it).

- [ ] **Step 1: Write the failing tests.**
  - `test_valen.gd`: replace the three "preview" checks with: `GameScene.route("valen")[0] == "breach"`, `GameScene.route("valen").slice(1) == GameScene.route("seraphine").slice(1)`, every chapter's `route` has `valen`, `not GameScene.PREVIEW_LEADS.has("valen")`.
  - `test_story.gd`: `breach.arrive` and `breach.orion` lines for both choices, exactly as the spec, ending with `orion` set to the choice.
  - `test_flow.gd`: `app.begin("valen")` → the scene `breach.arrive` is active, `progress.cfg` saves `lead = valen` and `level = breach`, `story.muted == false`.
- [ ] **Step 2: Run, expect failure** (`test_valen`, `test_story`, `test_flow`).
- [ ] **Step 3: Build the level.** `breach.json`, shaped like `undercroft.json`: name "The Breach", width 3900, start (120, 0), exitX 3700, killY -260. Ground with one gap bridged by a moving one-way platform; a two-step rubble climb (one-way ledges at y 72-90 and 157-175) to a secret pickup at y 220; one timed spark hazard after Orion; checkpoints at 1970 and 2700; four pickups. Enemies: two scrap drones near 900, then a forged soldier and a drone together near 1500 (two at once is where his hold pays); after Orion, two forged soldiers and a drone. Partner `orion` at x 2050. Scenes: `breach.arrive` on `start`, `breach.orion` on `partnerJoins`.
- [ ] **Step 4: Wire it.** Add `breach` to `index.levels` after `undercroft`; `route.valen` in every chapter (`breach` replaces `sun_gauges` in Chapter 1; Chapters 2-4 copy Seraphine's); a `factions` entry `{"id": "dawnfaith", "lead": "valen", "opening": "breach"}` after Seraphine's; `PREVIEW_LEADS := {}`. Update `game_scene.gd`'s comment on `--lead` and `PREVIEW_LEADS`.
- [ ] **Step 5: Run the tests, then the level checks.** `test_valen`, `test_story`, `test_flow` pass; `test_levels.gd` reports every level finished for every lead, Breach included. If the bot fails the Breach, change the level (gap width, enemy spacing), not the bot.
- [ ] **Step 6: Both replays.** `tests/replay.gd -- --pilot` (64/64) and `--dir=golden_godot --pilot` (42/42), unchanged.
- [ ] **Step 7: Commit** — "Valen's opening, The Breach, and his own route (DEC-026)".

### Task 3: The hero pick at New Game

**Files:**
- Modify: `game/menu_overlay.gd`, `game/game_app.gd`
- Test: `tests/test_flow.gd`

**Interfaces:**
- Produces: `GameApp.Screen.HERO_PICK`; `GameApp.pick_faction(id: String) -> void` (one lead: `begin(lead)`; more: sets `picked_faction`, opens `HERO_PICK`); `MenuOverlay.FACTION_CARDS[i].leads: Array[String]`; `MenuOverlay.LEAD_CARDS: Dictionary` keyed by lead (title, quote, motive). Command line `--menu heroes` opens the Dawnfaith hero pick.

- [ ] **Step 1: Write the failing tests** in `test_flow.gd`: `pick_faction("foundry")` starts Caelen at once; `pick_faction("dawnfaith")` → `HERO_PICK`, `picked_faction == "dawnfaith"`; from there Back (and Escape) → `FACTION_PICK`; choosing Valen → `begin("valen")`; choosing Seraphine → her opening `sun_gauges`. The hero screen builds two cards, Seraphine then Valen; Valen's card text is title "The Paladin", quote "As long as one light still burns, we fight.", motive "Go in through the breach. Break the machines where they're made."
- [ ] **Step 2: Run, expect failure.**
- [ ] **Step 3: Implement.** Faction cards tap `pick_faction`. The Dawnfaith faction card shows both portraits side by side, the names "Seraphine · Valen", and the motive "Two ways in. Choose your hero next." Single-lead cards stay as they are. The hero screen reuses `_faction_card` with each lead's `LEAD_CARDS` entry and the faction's colour, with the header "CHOOSE A HERO" / "The Dawnfaith", Back to the faction pick, and keys 1-2.
- [ ] **Step 4: Run the tests, expect pass.** Then take snapshots: `$G --path . -- --menu factions --snapshot $S/snap` and `--menu heroes`, and check both at iPhone landscape size: no overlap, no clipping.
- [ ] **Step 5: Commit** — "New Game: a hero pick for factions with more than one lead (DEC-026)".

### Task 4: Docs, full run, review, PR

**Files:**
- Modify: `docs/BACKLOG.md`, `UniverseBible/Games/TheLastLight2D.md` (Valen on the menus), the spec's builder section (the splice used, if it differs).

- [ ] **Step 1:** Full suite, levels, both replays; record counts.
- [ ] **Step 2:** Update the docs; commit.
- [ ] **Step 3:** One fresh reviewer (Fable if it launches, else Opus) on `feat/valen-kit..feat/valen-story`; fix findings with tests; rerun everything.
- [ ] **Step 4:** Push; open the PR against `feat/valen-kit`; wait for CI. Merge waits for the creator's yes.
