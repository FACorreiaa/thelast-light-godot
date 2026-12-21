# Chapter 4's Story Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Chapter 4 gets six new scenes (`scaffold.arrive`, `still.arrive`, `mason.wake`, `mason.end`,
`corona.arrive`, `heart.wake`), with a line for each of the 7 leads and Orion's thread about his past.

**Architecture:** Story and level data only.
- The scenes go in `data/story/chapter4.json`, in the `warden.wake` shape (`data/story/chapter1.json`).
- Five level files cue them on existing cues: `start`, `bossWakes` and `complete`.
- No code under `sim/` or `game/` changes.
- The Godot goldens of the five levels move by design: a firing scene adds a `scene` event and a `firedScenes` entry.
  They are re-recorded in a commit of their own, with a check that nothing else moved.

**Tech Stack:** Godot 4.7, statically typed GDScript, headless SceneTree tests, Python 3 for the trace check.
Godot binary: `~/Downloads/Godot.app/Contents/MacOS/Godot` (pass it as `GODOT=` to `tools/run_tests.sh`).

**Spec:** `docs/superpowers/specs/2026-12-19-chapter4-story-design.md` (approved, DEC-037). The scene tables there are
the exact text: copy every line from them verbatim.

**Branch:** `feat/chapter4-story`, off `docs/chapter4-story` (spec, `821fc28`), which is off main `a8872b8`.

## Global Constraints

- Every line is exactly as in the spec's scene tables, with the speaker in capitals. Apostrophes are as in the spec.
- The safe wording throughout. In `mason.end`, call 4 is **yes**: `orion` → `orion2` → `orion3` ("I did, many times,
  before that night.") → `orion4` (the lamp line) → lead chain → `trusted` / `watched` / `neutral`. Valen's line is
  "Then you've stood on both sides of people. I know which side I'm walking with."
- Lead chain order, as in every shared scene: caelen → seraphine → valen → elyra → lira → xaj → nimue. Each lead line
  has `requires.lead`; its `otherwise` goes to the next lead, and Nimue's `otherwise` goes to Orion's line. Every lead
  line's `next` goes to Orion's line.
- In the three arrival scenes, Orion's line has no `requires`: everyone sees it. In `mason.wake`, `mason.end` and
  `heart.wake`, Orion's line is chosen by `requires.orion` (`trusted`, then `watched`), with `neutral` as the fallback.
- `mason.end` has `"start": "orion"`.
- Nothing longer than 129 characters, the longest shipped line (`lamp.wake` trusted).
- No shipped line changes: `approach.arrive`, `heart.end`, `engine.epilogue`, Chapters 1 to 3 all stay.
  `tests/golden/story.json` does not change, and `Story.Library.problems()` stays equal to its golden list.
- No file under `sim/` or `game/` changes (`tools/check_sim.sh` clean). The 64 Swift replays do not move.
- Godot goldens: only the 28 traces of `scaffold_ways`, `still_quarter`, `corona_stair`, `masons_span` and `heart`
  may change. `eclipse_approach` already has its scene and must not move. No trace is added or removed.
- Merging needs the creator's yes for this PR. Earlier yeses do not carry over.

## Review Focus

1. **A missing trust choice.** If the Orion flag is unset, the three boss scenes show his `neutral` line, never
   nothing. Task 1 tests every lead with `trusted`, `watched` and unset.
2. **A missing lead flag.** With no lead set, a scene shows only Orion's line and never Nimue's, since Nimue's line has
   its own `requires`. Task 1 tests flags `{}` on all six scenes.
3. **A boss intro that never plays.** `bossWakes` has never been used in these two arenas. Task 2 runs every lead
   through `masons_span` and `heart` and checks that the wake scene fires on the step of the boss's `woke` event and
   before the end scene.
4. **A re-record that hides a real change.** A golden could move for some reason other than the new scenes. Task 2's
   trace check fails if any input, the frame count or the outcome differs. A state dump diff at the last step must
   show only `firedScenes`.
5. **Two overlays at a boss wake.** The intro dialogue and the boss card fire together. That is the same as
   `warden.wake` in the Warden's Gate, but these two arenas haven't been seen that way. Task 4 takes a desktop snapshot of each
   boss wake.

---

### Task 1: The six scenes and their story test

**Files:**
- Modify: `data/story/chapter4.json` (add six scenes, leave the three shipped ones byte-identical)
- Test: `tests/test_story.gd` (new `_chapter4_scenes`, called from `_port_scenes`'s return)

**Interfaces:**
- Consumes: `_lines(lib, scene, flags) -> Array` of `"SPEAKER|text"` (exists).
- Produces: scene ids `scaffold.arrive`, `still.arrive`, `mason.wake`, `mason.end`, `corona.arrive` and `heart.wake`,
  which Task 2 cues.

- [ ] **Step 1: Write the failing test** `func _chapter4_scenes(lib: Story.Library) -> int` in `tests/test_story.gd`.
  Add it to the sum `_port_scenes` returns.
  - **Tables:**
    - `LEADS4` maps scene → lead → `"SPEAKER|text"`, for the 7 leads in the six scenes.
    - `ORION4` maps scene → `{"any": ...}` for the arrival scenes, or `{"trusted", "watched", "neutral"}` for the rest.
    - `MASON_END_HEAD` is the four Orion lines that open `mason.end`.

    All strings are copied from the spec.
  - **For each scene × each of the 7 leads × each choice in `["trusted", "watched", ""]`** (`""` means the `orion` key
    is left out of the flags), expect:
    - arrival scenes: `[lead line, ORION any]`;
    - `mason.wake` and `heart.wake`: `[lead line, ORION by choice]`, with `""` giving `neutral`;
    - `mason.end`: `MASON_END_HEAD + [lead line, ORION by choice]`.

    Print `MISMATCH chapter4 <scene> <flags>: <got>` and count it bad.
  - **Flags `{}` on each scene:** expect only the Orion part (the head plus `neutral` for `mason.end`; `any` or
    `neutral` elsewhere).
  - **Every scene in every chapter file:** no line's text is longer than 129 characters. Print
    `TOO LONG <scene>.<key> (<n>)`.

- [ ] **Step 2: Run the test and check that it fails.**
  Run: `~/Downloads/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_story.gd`
  Expected: `MISMATCH chapter4 scaffold.arrive ...` lines, and a last line of `story: N runs, M mismatched` with M > 0.

- [ ] **Step 3: Add the six scenes to `data/story/chapter4.json`.** Follow the shape in Global Constraints. Keys in
  each scene are the spec's table keys (`caelen` … `nimue`, `orion`, or `trusted` / `watched` / `neutral`; in
  `mason.end` also `orion2` to `orion4`). The JSON stays two-space indented like the file.

- [ ] **Step 4: Run the test and check that it passes.**
  Run: the same command. Expected: `story: N runs, 0 mismatched`, with no SCRIPT ERROR.
  Run: `git diff --stat data/story/chapter1.json data/story/chapter2.json data/story/chapter3.json tests/golden`
  Expected: empty.

- [ ] **Step 5: Commit.**
  ```bash
  git add data/story/chapter4.json tests/test_story.gd
  git commit -m "Chapter 4 story: six scenes and Orion's thread (DEC-037)"
  ```

### Task 2: Cue the scenes, prove the boss intros fire, re-record the goldens

**Files:**
- Modify: `data/levels/scaffold_ways.json`, `still_quarter.json`, `corona_stair.json`, `masons_span.json`,
  `heart.json` (the `scenes` arrays)
- Modify: `tests/test_levels.gd` (new `_chapter4_cues`)
- Create: `tools/diff_traces.py`
- Modify: 28 files in `tests/golden_godot/*.trace` (the re-record), and `runs.json` must come out unchanged

**Interfaces:**
- Consumes: Task 1's scene ids. `_traverse(level_id, seed, fights, lead) -> {"world", "events"}` in `test_levels.gd`.
- Produces: `tools/diff_traces.py OLD NEW`, which exits 0 when the two traces have the same header, the same line count
  and the same input columns (fields 2 and 3) on every line. It prints `first state change: step N` and
  `event changes: [steps]`.

- [ ] **Step 1: Write the failing test** `func _chapter4_cues() -> void` in `tests/test_levels.gd`, called from
  `_init` before the final print.
  - Use `_traverse(id, 1, true, lead)`.
  - The ids of `scene` events, in order, must be:
    - `scaffold_ways`, `still_quarter`, `corona_stair` (with `caelen`): `["scaffold.arrive"]`, `["still.arrive"]` and
      `["corona.arrive"]`;
    - `masons_span`, with every lead of the 7: `["mason.wake", "mason.end"]`;
    - `heart`, with every lead of the 7: `["heart.wake", "heart.end"]`.
  - For the two boss arenas, the wake scene's event must come right after that run's first `woke` event, in the same
    step's events.

  `check(...)` each, naming level and lead.

- [ ] **Step 2: Run the test and check that it fails.**
  Run: `~/Downloads/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_levels.gd`
  Expected: `FAIL` lines for the five levels.

- [ ] **Step 3: Add the cues.**
  - `scaffold_ways`, `still_quarter`, `corona_stair`: `[{"scene": "<id>", "cue": "start"}]`.
  - `masons_span`: `[{"scene": "mason.wake", "cue": "bossWakes"}, {"scene": "mason.end", "cue": "complete"}]`.
  - `heart`: `heart.wake` on `bossWakes`, placed before the existing `heart.end`.

- [ ] **Step 4: Run the test and check that it passes.**
  Run: the same command. Expected: `levels: N checks, 0 failed`.

- [ ] **Step 5: Commit the cues and the test** (the goldens fail until Step 9; that's expected):
  `git commit -m "Chapter 4 story: cue the six scenes; test that both boss intros fire"`.

- [ ] **Step 6: Write `tools/diff_traces.py`** to the Interfaces contract above. Trace format: the first line is the
  JSON header, the second is the step-0 state hash, then one `"<hash> <move bits> <flags> #<events hash>"` line per
  step. The script only reads; it never writes.

- [ ] **Step 7: Re-record the 28 traces with the recorder's own arguments.** Run each line below from the repo root.
  `G` is `~/Downloads/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tools/record_golden.gd --`.
  ```
  $G --levels=scaffold_ways,still_quarter,corona_stair,masons_span,heart
  $G --levels=corona_stair,heart --chapter-steps
  $G --levels=corona_stair --chapter-steps --lead=valen
  for l in seraphine valen elyra lira xaj nimue; do $G --levels=heart --chapter-steps --lead=$l; done
  ```
  Then run `git status --short tests/golden_godot`. Expected: exactly the 28 traces listed by the `runs.json` filter
  for those five levels, all modified (` M`). No new file, and `runs.json` unchanged.

  If anything else shows up, stop: `git checkout` the extras and find out why before going on.

- [ ] **Step 8: Check the re-record.**
  - **Traces:** for each changed trace, run
    `python3 tools/diff_traces.py <(git show HEAD:tests/golden_godot/X.trace) tests/golden_godot/X.trace`.
    - Expected exit 0 for every trace.
    - `event changes` must have one step for `scaffold_ways`, `still_quarter`, `corona_stair` and `heart`, and two
      for `masons_span`.
    - `first state change` must equal the first event change.
  - **State dumps:** compare one fighting run per level at its last step (its `frames`). Old state: in a worktree of
    main (`git worktree add <scratchpad>/main a8872b8`), run
    `$GODOT --headless --path <worktree> -s res://tests/replay.gd -- --dir=golden_godot --run=X --dump=<frames>`.
    Run `$GODOT --headless --path <worktree> --import` once first. Both runs write the same
    `user://dump-<id>-<N>.json`, so copy the old dump to the scratchpad before making the new one.
    New state: the same command in this repo. Then run `python3 tools/diff_state.py old.json new.json`.
    - Expected: only `$.firedScenes` lines.
    - Remove the worktree afterwards.

- [ ] **Step 9: Run the whole suite.**
  Run: `GODOT=~/Downloads/Godot.app/Contents/MacOS/Godot tools/run_tests.sh`
  Expected: every line passes, including `replay: 64/64 runs match` and `replay golden_godot: 72/72 runs match`.
  Also run `tests/test_levels.gd` in full (CI runs it): `levels: N checks, 0 failed`.

- [ ] **Step 10: Commit the re-record on its own,** with the Step 8 numbers in the body:
  ```bash
  git add tools/diff_traces.py tests/golden_godot
  git commit -m "Re-record Chapter 4 Godot goldens: the new scenes fire

  28 traces. Inputs, frames and outcome identical (tools/diff_traces.py); events differ only on the
  scene steps; last-step state differs only in firedScenes (diff_state.py)."
  ```

### Task 3: The bible

**Files:** `UniverseBible/DECISION_LOG.md`, `UniverseBible/CANON.md`, `UniverseBible/Characters/Orion.md`,
`UniverseBible/Games/TheLastLight2D.md`, `UniverseBible/Locations/` (the Still Quarter and Scaffold Ways entries), and
`docs/BACKLOG.md`.

- [ ] **Step 1: Add DEC-037 to `DECISION_LOG.md`** after DEC-036, in the shape of DEC-035. Quote the creator's words
  as recorded in the spec's status block, and say that a Fable canon review checked the draft first.
  - **Settled:** Orion was built for disposal and sent to end people, had done it many times, and stopped when one of
    them held up a lamp.
  - **Still UNKNOWN:** who sent him, why, where and when; what became of the Still Quarter's people (WC-025); who
    issued Elyra's order (WC-034); and whether a machine can touch magic.
  - If DRAFT-023 is in "Drafts awaiting a decision", remove it.

- [ ] **Step 2: `CANON.md`.**
  - Add WC-047 to WC-050 exactly as in the spec's claims table, as WORKING, source DEC-037.
  - Amend WC-033 to name the lamp, and say he doesn't know why it stopped him.

- [ ] **Step 3: `Characters/Orion.md`.**
  - His history moves to WORKING: disposal, ended people many times, the lamp.
  - "Wouldn't convert" and "broke his own restraint" stay PROPOSED.

- [ ] **Step 4: `Games/TheLastLight2D.md`.**
  - Chapter 4 lists its nine scenes and their cues.
  - Orion's thread gets one line per beat: hint, recognition, confession, lamp, Heart.

- [ ] **Step 5: `Locations`.**
  - Still Quarter: WC-049, and WC-025 still UNKNOWN.
  - Scaffold Ways: WC-050.

- [ ] **Step 6: `docs/BACKLOG.md`.**
  - Chapter 4's story is done; mark DEC-037.
  - Note that Xaj's opening look is approved: the creator said "looks cool".
  - Open item: a mid-level `reach` cue for the Still Quarter once Stand-ins exist (spec approach 3).

- [ ] **Step 7: Scan the bible and `data/story/*.json`** with `grep -rn -i "not convert\|would not convert\|I served"`.
  - Expected: no hit that states the bold wording as fact.
  - Fix any hit that contradicts WC-047.

- [ ] **Step 8: Commit:** `git commit -m "Bible: DEC-037, WC-047 to WC-050, Orion's history (Chapter 4 story)"`.

### Task 4: Look at it, review it, open the PR

- [ ] **Step 1: Snapshot each boss wake on the desktop.** Run:
  `~/Downloads/Godot.app/Contents/MacOS/Godot --path . -- --level <N> --lead valen --snapshot <scratchpad>/snap --frames 2400`.
  - `--level N` is an index into the lead's route (`_levels`, `game/game_scene.gd:141`): use the index of
    `masons_span`, then of `heart`, in Valen's route.
  - The boss wakes only when the hero comes near. Use `--demo` if it drives with the autopilot (read
    `game/game_scene.gd` around line 119); otherwise walk in by hand.
  - Open the snapshot taken after the wake.
  - Expected: the intro dialogue box and the boss card are both readable and neither covers the other's text.
  - If one covers the other, stop and report it. The fix is game code, outside this plan.

- [ ] **Step 2: Fable review of the branch.** Dispatch a Fable reviewer with:
  - the spec, this plan, and `git diff main...HEAD`;
  - the job: every line verbatim against the spec, the anti-goals in the spec, and the re-record evidence.

  Fix real findings. A finding against a line the creator approved goes to the creator; don't fix it.

- [ ] **Step 3: Push and open the PR.**
  - Run `git push -u origin feat/chapter4-story`, then `gh pr create`.
  - The body gives:
    - what the six scenes are;
    - DEC-037;
    - the re-record evidence;
    - the snapshot result;
    - "Merging needs the creator's yes."
  - Do not merge.
