# Elyra's Story Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Elyra plays as a full lead: her own opening (The Repair Bay), her line in all 21 shared scenes, her epilogue, and her card on the Foundry's hero pick.

**Architecture:** The same shape as Valen's story. Story text is data: each shared scene gains an `elyra` branch in its
lead chain. Her route becomes real in `data/index.json`, so `GameScene.PREVIEW_LEADS` empties and the generic save,
story and progression paths take over. The hero pick already handles a faction with two leads; the Foundry becomes one.

**Tech Stack:** Godot 4.7.2, statically typed GDScript, headless SceneTree tests.

**Spec:** `docs/superpowers/specs/2026-12-13-elyra-story-design.md` (approved, DEC-029).

**Branch:** `feat/elyra-story`, off main (kit merged in PR #8).

## Global Constraints

- Every line exactly as in the spec, speaker in capitals. `protocol.end` uses the main form, not the safer variant.
- The other leads' scenes show the same lines as before; `tests/golden/story.json` does not change.
- `Story.Library.problems()` stays equal to the golden list.
- The sim is untouched. The 64 Swift and 52 Godot replays (`--pilot`) do not move. If her own runs do move, find out why
  before re-recording, and re-record in a commit of its own.
- No new player-visible writing beyond the spec. The Foundry's faction card reuses the Dawnfaith card's
  "Two ways in. Choose your hero next." (reported to the creator as a reuse).

## Review Focus

1. A saved Caelen run loads unchanged, and Caelen's route does not move.
2. Key 1 on the faction pick used to start Caelen at once; it now opens the Foundry's hero pick, and Back returns.
3. An Elyra run in Chapter 4 never shows a Nimue line (the fallback in `approach.arrive`, `heart.end`, `engine.epilogue`).
4. `--lead elyra` now saves and plays scenes, like any lead.
5. The Repair Bay can be finished by any lead, walking or fighting, without a fall the checkpoints do not cover.

---

### Task 1: Her lines in the 22 branching scenes (21 shared, plus the epilogue)

**Files:** Modify `data/story/chapter1.json` to `chapter4.json`; test `tests/test_story.gd`.

**Interfaces:** Produces line ids `elyra`, `elyra2` (`roofs.arrive`, `vault.wake`), `elyra_trusted` / `elyra_watched` (`engine.epilogue`), selected by flag `lead: elyra`.

- [ ] **Step 1: Failing test.** Split `_valen_scenes` so the shared tails and the per-lead walk are reusable, and add `_elyra_scenes(lib)` with a 22-row table copied from the spec, both Orion choices, and the check that no line has another lead as speaker (Valen added to the list for her; Elyra for him).
- [ ] **Step 2: Run, expect 22 scenes mismatched.** `timeout 120 $G --headless --path . -s tests/test_story.gd`
- [ ] **Step 3: Splice.** Between Valen and Nimue: `elyra.otherwise` = old `valen.otherwise`, `valen.otherwise = "elyra"`, `elyra.next` = `valen.next` unless she has a second line, which then takes that `next`.
- [ ] **Step 4: Run, expect 0 mismatched.** Check the JSON diff adds lines only, apart from each `valen.otherwise`.
- [ ] **Step 5: Commit** "Elyra's lines in the 21 shared scenes, and her epilogue (DEC-029)".

### Task 2: The Repair Bay, her route, and no longer a preview

**Files:** Create `data/levels/repair_bay.json`. Modify `data/story/chapter1.json` (`repair.arrive`, `repair.orion`), `data/index.json`, `game/game_scene.gd` (`PREVIEW_LEADS`). Test `tests/test_elyra.gd`, `tests/test_story.gd`, `tests/test_flow.gd`.

**Interfaces:** Produces `GameScene.route("elyra")` = `["repair_bay"]` + Caelen's route without `awakening`; `GameScene.PREVIEW_LEADS == {}`.

- [ ] **Step 1: Failing tests.**
  - `test_elyra.gd`: the preview checks become: route opens at `repair_bay`, the rest equals Caelen's `slice(1)`, every chapter has `route.elyra`, `factions` has foundry/elyra/repair_bay after foundry/caelen, not in `PREVIEW_LEADS`. New `_repair_bay()`: every enemy in the level is one of Rewire's `machines`; a pair stands within Rewire's reach before Orion joins; the bot playing her (real health, seeds 1 to 3) finishes and turns at least one machine before `partnerJoined`.
  - `test_story.gd`: `repair.arrive`, and `repair.orion` for both picks, exactly as the spec.
  - `test_flow.gd`: `_elyra_run()` like `_valen_run()`: not muted, opens at The Repair Bay, `repair.arrive` plays, saved as `elyra` / `repair_bay`.
- [ ] **Step 2: Run, expect failure** in all three.
- [ ] **Step 3: Build the level.** Width 3900, start (120, 0), exit 3700, killY -260, pickups 4 (one secret), checkpoints 2 or more. Beats: two scrap drones close together (turn one, it fights the other); one-way gantries to the secret; a forged soldier with a drone; a lift up to a raised repair floor with a sentry core; Orion there; back down to a soldier and two drones; one timed arc before the exit. If the bot fails it, change the level, not the bot.
- [ ] **Step 4: Wire it.** `repair_bay` in `levels` after `breach`; `route.elyra` in each chapter; the `factions` entry after Caelen's; `PREVIEW_LEADS` empty, comment updated.
- [ ] **Step 5: Run** the three tests, then `tests/test_levels.gd`: 0 failed.
- [ ] **Step 6: Replays** 64/64 and 52/52.
- [ ] **Step 7: Commit** "Elyra's opening, The Repair Bay, and her own route (DEC-029)".

### Task 3: Her card on the Foundry's hero pick

**Files:** Modify `game/menu_overlay.gd`, `game/game_app.gd` (`--menu heroes` takes the faction from `--faction`, default Dawnfaith). Test `tests/test_flow.gd`.

- [ ] **Step 1: Failing tests.** Five portraits on the faction pick; "Caelen · Elyra" on the Foundry card; key 1 opens the Foundry's hero pick (Caelen, then Elyra); her card reads THE ENGINEER, “There's always another way.”, "Bring the defector unit in for correction. Not for scrap."; key 2 there starts her at The Repair Bay, key 1 Caelen at Awakening; Nimue still starts at once.
- [ ] **Step 2: Run, expect failure. Step 3: Implement** (`FACTION_CARDS[0].leads`, its motive, `LEAD_CARDS.elyra`). **Step 4: Run, expect pass**, then snapshots of both screens: no overlap, no clipping.
- [ ] **Step 5: Commit** "New Game: Elyra on the Foundry's hero pick (DEC-029)".

### Task 4: Docs, full run, review, PR

- [ ] Full suite, all levels, both replays; record the counts.
- [ ] `docs/BACKLOG.md`, `UniverseBible/Games/TheLastLight2D.md`, `Characters/Elyra.md`: the story is in the game. Commit.
- [ ] Self-review of the branch diff (subagents are blocked here; say so). Fix with tests.
- [ ] Push, open the PR against main, wait for CI. Merge waits for the creator's yes.
