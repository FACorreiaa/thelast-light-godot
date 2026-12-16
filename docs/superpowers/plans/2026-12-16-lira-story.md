# Lira's Story Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lira plays as a full lead. She gets her own opening (The Record Hall), a line in all 21 shared scenes, her
epilogue, and her card on the Dawnfaith's hero pick, which grows to three cards.

**Architecture:** The same shape as Elyra's story.
- Story text is data: each shared scene gains a `lira` branch in its lead chain.
- Her route becomes real in `data/index.json`, so `GameScene.PREVIEW_LEADS` empties. The generic save, story and
  progression paths then take over.
- The hero pick already handles two leads per faction. The Dawnfaith gets a third.

**Tech Stack:** Godot 4.7.2, statically typed GDScript, headless SceneTree tests.

**Spec:** `docs/superpowers/specs/2026-12-16-lira-story-design.md` (approved, DEC-033).

**Branch:** `feat/lira-story`, off `docs/lira-story` (spec, DEC-033), which is off main `a8c58ed`.

## Global Constraints

- Every line is exactly as in the spec, with the speaker in capitals.
- The other leads' scenes show the same lines as before; `tests/golden/story.json` does not change.
- `Story.Library.problems()` stays equal to the golden list.
- The sim is untouched. The 64 Swift and 62 Godot replays (`--pilot`) do not move. If her own runs move, find out why
  before re-recording, and re-record in a commit of its own.
- No new player-visible writing beyond the spec, except this ruling (report it to the creator): the Dawnfaith faction
  card's "Two ways in. Choose your hero next." becomes "Three ways in. Choose your hero next."
- Merging needs the creator's yes for this PR. The kit's yes does not carry over.

## Review Focus

1. A saved Seraphine or Valen run loads unchanged, and their routes do not move.
2. The Dawnfaith hero pick with three cards: every card fits iPhone landscape (1334x750 logical, safe area) with no
   overlap or clipping; keys 1, 2 and 3 pick in order; Back returns to the faction pick.
3. A Lira run in Chapter 4 never shows a Nimue line: the fallback in `approach.arrive`, `heart.end` and
   `engine.epilogue`.
4. `--lead lira` now saves and plays scenes, like any lead.
5. The Record Hall can be finished by any lead, walking or fighting, without a fall the checkpoints do not cover.

---

### Task 1: Her lines in the 22 branching scenes (21 shared, plus the epilogue)

**Files:** Modify `data/story/chapter1.json` to `chapter4.json`. Test: `tests/test_story.gd`.

**Interfaces:** Produces these line ids, selected by flag `lead: lira`:
- `lira` in every branching scene;
- `lira2` in `roofs.arrive` and `vault.wake`;
- `lira_trusted` / `lira_watched` in `engine.epilogue`.

- [ ] **Step 1: Failing test.** Add `_lira_scenes(lib)` beside `_elyra_scenes`, using `_lead_scenes`:
  - a 22-row table copied from the spec;
  - both Orion choices in the epilogue;
  - a check that no line has another lead as speaker. Add Elyra to the list for her, and Lira to Elyra's and Valen's
    lists.
  - Add it to the sum at `tests/test_story.gd:93`.
- [ ] **Step 2: Run, expect 22 scenes mismatched.** `timeout 120 $G --headless --path . -s tests/test_story.gd`
- [ ] **Step 3: Splice Lira in between Elyra and Nimue.**
  - `lira.otherwise` = the old `elyra.otherwise`, and `elyra.otherwise = "lira"`.
  - `lira.next` = `elyra.next`, unless she has a second line, which then takes that `next`.
  - In `vault.wake`, the Cinder King's line `lira` comes first, then LIRA `lira2`, then `price`.
- [ ] **Step 4: Run, expect 0 mismatched.** Check that the JSON diff only adds lines, apart from each
  `elyra.otherwise`.
- [ ] **Step 5: Commit** "Lira's lines in the 21 shared scenes, and her epilogue (DEC-033)".

### Task 2: The Record Hall, her route, and no longer a preview

**Files:**
- Create `data/levels/record_hall.json`.
- Modify `data/story/chapter1.json` (`records.arrive`, `records.orion`), `data/index.json`, `game/game_scene.gd`
  (`PREVIEW_LEADS`).
- Test `tests/test_lira.gd`, `tests/test_story.gd`, `tests/test_flow.gd`.

**Interfaces:** Produces:
- `GameScene.route("lira")` = `["record_hall"]` + Seraphine's route without `sun_gauges`;
- `GameScene.PREVIEW_LEADS == {}`.

- [ ] **Step 1: Failing tests.**
  - `test_lira.gd`, new `_record_hall()`:
    - Her route opens at `record_hall`, and the rest equals Seraphine's `slice(1)`.
    - Every chapter has `route.lira`.
    - `factions` has dawnfaith/lira/record_hall after dawnfaith/valen.
    - She is not in `PREVIEW_LEADS`.
    - Before `partnerJoined`, the first enemy group wakes at least 300 units from where the bot stands, so a reading
      fits.
    - The bot playing her (real health, seeds 1 to 3) finishes and has at least one `recited` before `partnerJoined`.
  - `test_story.gd`: `records.arrive`, and `records.orion` for both picks, exactly as the spec says, in a
    `_record_hall(lib)` beside `_repair_bay`.
  - `test_flow.gd`: `_lira_run()`, like `_elyra_run()`. Not muted; opens at The Record Hall; `records.arrive` plays;
    saved as `lira` / `record_hall`.
- [ ] **Step 2: Run, expect failure** in all three.
- [ ] **Step 3: Build the level.**
  - Width 3900, start (120, 0), exit 3700, killY -260, 4 pickups (one secret), 2 or more checkpoints.
  - Beats, in order:
    1. a long reading floor between shelves, where a soldier pair wakes at range (her first reading);
    2. one-way stacks up to the secret;
    3. a drone pair over a gap;
    4. Orion among the upper shelves;
    5. down to a soldier and a sentry core;
    6. one timed arc before the exit.
  - If the bot fails it, change the level, not the bot.
- [ ] **Step 4: Wire it.**
  - Add `record_hall` to `levels` after `repair_bay`.
  - Add `route.lira` to each chapter.
  - Add the `factions` entry after Valen's.
  - Empty `PREVIEW_LEADS` and update its comment.
  - Commit the generated `tests/test_lira.gd.uid`.
- [ ] **Step 5: Run** the three tests, then `tests/test_levels.gd`: 0 failed.
- [ ] **Step 6: Replays.** Expect 64/64 and 62/62. Her runs may move now that her route is real; find out why, then
  re-record only hers in a commit of its own.
- [ ] **Step 7: Commit** "Lira's opening, The Record Hall, and her own route (DEC-033)".

### Task 3: Her card on the Dawnfaith's hero pick

**Files:** Modify `game/menu_overlay.gd`. Test: `tests/test_flow.gd`.

- [ ] **Step 1: Failing tests.**
  - The Dawnfaith card on the faction pick reads "Seraphine · Valen · Lira" and "Three ways in. Choose your hero
    next."
  - Its hero pick shows three cards in order: Seraphine, Valen, Lira.
  - Her card reads THE SCHOLAR, “Faith without understanding is just fear.”, and "Read what the Foundry wrote down.
    Understand the dark before praying over it."
  - Key 3 there starts her at The Record Hall; keys 1 and 2 still start Seraphine and Valen.
  - Back returns to the faction pick.
  - The Foundry's pick is unchanged.
- [ ] **Step 2: Run, expect failure.**
- [ ] **Step 3: Implement.** Add the Dawnfaith entry in `FACTION_CARDS`, its motive, and `LEAD_CARDS.lira`. Widen
  `_hero_pick`'s panel only if three cards do not fit 640.
- [ ] **Step 4: Run, expect a pass.** Then take snapshots of the Dawnfaith hero pick on the dedicated simulator "LastLight
  iPhone" (shut it down after) and on desktop: no overlap, no clipping.
- [ ] **Step 5: Commit** "New Game: Lira on the Dawnfaith's hero pick (DEC-033)".

### Task 4: Docs, full run, review, PR

- [ ] Run the full suite, all levels, and both replays; record the counts.
- [ ] Update the docs and commit:
  - `docs/BACKLOG.md`: Lira's story is in the game; next is Xaj.
  - `UniverseBible/Games/TheLastLight2D.md`: openings table and epilogues.
  - `Characters/Lira.md`: opening, epilogue, relationships; the UNKNOWNs stay.
  - `Characters/Orion.md`: how he met Lira.
  - Wherever the Repair Bay is recorded: the Record Hall.
- [ ] Self-review of the branch diff. Subagents are blocked here; say so. Fix any finding with a test.
- [ ] Push, open the PR against main, and wait for CI. Merging waits for the creator's yes.
