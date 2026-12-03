# Hero Progression, Slice 2 (Seraphine + Nimue) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Seraphine and Nimue each get the three abilities in the design (4–6 and 7–9). The same machinery as
slice 1 carries them to bots, goldens, balance, hints and drawing, so every lead grows by the end of Chapter 3.

**Architecture:** Slice 1's machinery is reused as it stands: `data/progression.json`, `sim/progression.gd`,
`Fighter.step`, attack slots via `_start_slot`, the hint matcher and the NEW ABILITY card.

- Each ability is a step-gated branch in `sim/world.gd`, plus the `Fighter` fields it needs, which are canon only
  when non-default.
- Bot decisions that need the whole room (Shelter, Switchback) are `World` helpers. The autopilot calls them, and
  so does a world-side hook for an AI-controlled lead; the partner brain cannot see decoys.

**Tech Stack:** Godot 4.7.2, statically typed GDScript, headless test scripts (`extends SceneTree`).

**Spec:** `docs/superpowers/specs/2026-11-26-hero-progression-design.md` (approved 2026-11-26), rows 4–9 and the
notes under the table. Slice 1's plan (`2026-11-26-hero-progression-slice1.md`) and its review rulings in
`.superpowers/sdd/2026-11-26-hero-progression-slice1/progress.md` are the precedent.

## Global Constraints

- Step 0 is today's game.
  - All 64 Swift goldens and every step-0 Godot golden replay unchanged after every sim task.
  - Slice 1's step goldens (cinder_vault and oracles_terrace with Caelen, heart, corona_stair) may move only if a
    shared branch changes; a move is re-recorded in its own commit, saying why.
- Every new branch in the sim, the partner brain and the autopilot is gated on the step **before** any RNG draw.
- Tasks 1–6 touch nothing of Caelen's or Orion's: a moved Caelen step golden in them is a leak, not a re-record.
- Bosses keep their fight (slice 1's Break Guard precedent): Shadowstep does not pierce a boss's shield, Binding
  Bolt does not slow a boss, Flare does not stagger one.
- No new `InputFrame` field.
- `spec.attacks` is never extended; new swings are named slots.
- No new key in an event that exists at step 0. New event cases fire only at step > 0.
- `tuning.json`'s Swift entries stay untouched.
- New `Fighter` fields:
  - appear in `_port_canon()` only when non-default;
  - are copied in `copy()`.
- `Fighter.enter()` clears per-swing slot state as it does now.
- `tools/check_sim.sh` passes: no `minf`/`maxf`/`clampf`/`Vector2` in `sim/`.
- Eclipse guards cover every new swing that holds the hero in place and every relocation (spec "Eclipse guards").
  Acceptance: `test_eclipse`'s drop loop and `test_levels` pass with each lead at the chapter step.
- Names and card text are the design table's, verbatim (PROPOSED, DRAFT-015).
- Slot numbers are a first pass; only the balance pass tunes them, and only with the creator.
- Every fix gets a failing test first. Each new behaviour test is mutation-checked: break the branch and watch the
  test fail.
- Git and Godot:
  - Git: `export GIT_DIR="$PWD/.git" GIT_WORK_TREE="$PWD"`.
  - Godot: `G=~/Downloads/Godot.app/Contents/MacOS/Godot`.
  - Suite: `GODOT=$G tools/run_tests.sh`.
  - `tests/test_levels.gd` runs separately.

## Review Focus

1. **Shelter is used up only by a hit that would have landed.**
   - A parried, evaded, absorbed or invulnerable-frame hit leaves the ward on.
   - Hazards and falls ignore it.
   - Pinned in Task 2.
2. **Switchback refused** (decoy in the air, or on eclipse ground that is gone or going): nothing happens. No new
   decoy is placed, the cooldown is untouched, and the decoy stays. Pinned in Task 6.
3. **Flare bursts once.**
   - Struck and then expiring: one burst.
   - Killed by the hit: one burst.
   - A replaced decoy (a new one placed) bursts as it fades.
   - Pinned in Task 5.
4. **Shadowstep's target gone** (dead when she presses): the press is a plain swing. A living target is faced
   wherever it is.
   Pinned in Task 4.
5. **On eclipse ground, an AI lead does not start Sunburst, Shadowstep or Binding Bolt** when the swing would
   outlast the ground. The player still can. Pinned in Task 7.

---

### Task 1: Seraphine and Nimue data, and Binding Bolt

**Files:**
- Modify: `data/progression.json` (keys `seraphine`, `nimue`), `sim/world.gd` `_finisher_id` (~580)
- Test: `tests/test_progression.gd` (`_data`, new `_binding_bolt`)

**Interfaces:**
- Produces: abilities in `progression.json`, in the existing entry shape: id, step, name, card, button, pose,
  optional slot, hint, plus the extra numbers listed.
  - **seraphine**
    - `binding_bolt`, step 1, pose 1, slot: windup 10, active 3, recovery 20, damage 16.0, reach 300.0, height
      26.0, yOffset 44.0, knockback 160.0, lunge 0.0, hitstun 18, hitStop 4, holdsStill false, slowFrames 120,
      bothSides false, effect strike. Hint: swing, id, index 1, "Attack again: Binding Bolt".
    - `shelter` (name "Light Listens: Shelter"), step 2, `"frames": 180`, button special. Hint: event `warded`,
      field `by`, "Your heal also shields from the next hit".
    - `sunburst`, step 3, pose 0, `"late": 6`, `"after": 10`. Slot: windup 3, active 4, recovery 16, damage 12.0,
      reach 70.0, height 80.0, yOffset 4.0, knockback 420.0, lunge 0.0, hitstun 22, hitStop 5, holdsStill false,
      slowFrames 0, bothSides true, effect strike. Hint: `dodged`, id, "Attack as a dodge ends: Sunburst".
  - **nimue**
    - `shadowstep`, step 1, pose 2, `"window": 40`, `"ignoresShield": true`. Slot: windup 3, active 3, recovery 14,
      damage 22.0, reach 90.0, height 30.0, yOffset 42.0, knockback 200.0, lunge 20.0, hitstun 24, hitStop 6,
      holdsStill false, slowFrames 0, bothSides false, effect strike. Hint: `shadowed`, id, "Attack now:
      Shadowstep".
    - `flare` (name "Lantern Trick: Flare"), step 2, `"reach": 140`, `"stagger": 60`. Hint: `decoyBurst`, `by`, "Your
      decoy bursts when struck or when it fades".
    - `switchback`, step 3. Hint: `switchReady`, `by`, "Special while your decoy stands: Switchback".
  - Card texts are the design table's.
- Produces: `_finisher_id` returns `"binding_bolt"` for Seraphine when `has(f, "binding_bolt")`. Her chain is 2
  swings, so the finisher follows swing 1. In `_land`, a slot's `slow_frames` skips a boss target (the kit's own
  slows, none of them heroes', are unchanged).

- [ ] **Step 1: Write the failing tests.**
  - `_data`: every hero has 3 abilities with steps 1, 2, 3.
  - `_binding_bolt`, at step 1: swing 0, then swing 1, then attack during swing 1's chain window. The third swing
    event is slot `"binding_bolt"`. The enemy it hits gets `slow_frames == 120` and emits `slowed`. At step 0 there
    is no third swing. Against a boss-kind target (`lineWarden` placed in the arena), Binding Bolt hits but does not
    slow.
- [ ] **Step 2: Run** `$G --headless --path . -s tests/test_progression.gd`. Expected: FAIL (no seraphine key, no finisher).
- [ ] **Step 3: Implement the data and the `_finisher_id` case.**
- [ ] **Step 4: Run progression and both replays.**
  - `$G --headless --path . -s res://tests/replay.gd -- --pilot`: 64/64.
  - `-- --dir=golden_godot --pilot`: all match.
- [ ] **Step 5: Commit** "Progression slice 2: Seraphine and Nimue data; Binding Bolt ends Seraphine's chain".

### Task 2: Light Listens: Shelter

**Files:** Modify: `sim/fighter.gd`, `sim/world.gd` (`_resolve_specials` heal, `_land`, `_update_strikes`, `_explode`, `_update` clocks). Test: `tests/test_progression.gd` `_shelter`.

**Interfaces:**
- Produces:
  - `Fighter.shelter_frames: int = 0`; canon key `shelterFrames`.
  - At step ≥ 2, the heal sets `shelter_frames = 180` on each hero it reaches, hurt or not, and emits
    `{"case": "warded", "id": hero, "by": caster}` for each.
  - `func _sheltered(t: int, events: Array) -> bool`:
    - if `fighters[t].shelter_frames > 0`: set it to 0, emit `{"case": "sheltered", "id": id}`, return true;
    - otherwise return false.
  - Called only after the evade, invulnerability, parry, Adapt-guard and Interpose checks have passed:
    - in `_land`, for an enemy attacker on a hero target, after the block test (only a hit that would land);
    - in `_update_strikes`, before the slow and damage, for a strike with damage > 0 (a slow-only strike slows and
      leaves the ward);
    - in `_explode`, before `_hurt`.
  - Hazards (`_level_rules`), `_fall` and dazzle (`_dazzle`, not a hit) never call it.
  - `shelter_frames` counts down once per frame in `_update`.

- [ ] **Step 1: Write the failing tests.**
  - Step 2 Seraphine heals with both heroes at full HP: both get `shelter_frames == 180`, two `warded` events.
  - A forged soldier's slash on a warded Caelen: no damage, one `sheltered`, the ward is gone; the next slash
    hurts.
  - A parried slash (Seraphine controlled, timed parry) keeps the ward.
  - A dodge-evaded slash keeps the ward.
  - An exploding scrapDrone (`_explode` with FUSE) is cancelled.
  - A hazard hit (`Level` with a hazard under the hero) hurts through the ward.
  - The ward runs out after 180 frames.
  - At step 1 the heal sets no ward.
- [ ] **Step 2: Run; expected FAIL.**
- [ ] **Step 3: Implement as in Interfaces.**
- [ ] **Step 4: Run progression and replays (as in Task 1).**
- [ ] **Step 5: Commit** "Progression: Light Listens: Shelter wards heroes the heal reaches against the next enemy hit".

### Task 3: Sunburst

**Files:** Modify: `sim/fighter.gd`, `sim/world.gd` (DODGE branch, `_end_dodge`, idle branch, `_update` clocks). Test: `_sunburst`.

**Interfaces:**
- Produces:
  - `Fighter.sunburst_frames: int = 0`; canon `sunburstFrames`.
  - Only a **fresh** press (`inp.attack` this frame) inside the window fires it; a press buffered from earlier in
    the dodge (the buffer is 10 frames, the late window opens at frame 10 of 16) gives today's plain swing.
  - In DODGE: a fresh press at `state_frame >= duration - late` starts slot `sunburst` when `has(f, "sunburst")`.
    That ends the dodge and sets `dodge_cooldown`, as `_end_dodge` does, without its idle entry.
  - `_end_dodge` sets `sunburst_frames = after` (10) when `has(f, "sunburst")`.
  - In the idle branch, after the Riposte case: a fresh press with `sunburst_frames > 0` → clear it, then
    `_start_slot(f, "sunburst", ...)`.
  - `sunburst_frames` counts down in `_update`.

- [ ] **Step 1: Write the failing tests.**
  - Step 3 Seraphine, attack pressed at dodge frame 12 of 16 → swing slot `sunburst`.
  - Pressed 5 frames after the dodge → `sunburst`.
  - Pressed 15 frames after → a kit swing (an int index).
  - Pressed only at dodge frame 6 (then neutral) → the dodge runs its full 16 frames, and the swing that follows is
    a kit swing, not `sunburst`.
  - An enemy on each side within 70 px is hit by one Sunburst; `hit` events for both.
  - At step 2: a kit swing after the dodge.
- [ ] **Step 2: Run; FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run progression and replays.**
- [ ] **Step 5: Commit** "Progression: Sunburst, Seraphine's burst out of a dodge".

### Task 4: Shadowstep

**Files:** Modify: `sim/fighter.gd`, `sim/world.gd` (`_start_dodge`, DODGE branch, `_end_dodge`, idle branch, `_land` block test). Test: `_shadowstep`.

**Interfaces:**
- Produces:
  - Fighter fields, canon only when non-default:
    - `passed_id: int = -1` (canon `passedId`): the first living enemy whose hurtbox overlapped hers during this
      dodge;
    - `backstab_for: int = -1` (canon `backstabFor`);
    - `backstab_frames: int = 0` (canon `backstabFrames`).
  - All three are set only when `has(f, "shadowstep")`. `_start_dodge` resets `passed_id` to -1.
  - `_end_dodge`: if that enemy is alive and now behind her (`(e.x - f.x) * f.facing < 0`), set
    `backstab_for = id`, `backstab_frames = window` (40) and emit `{"case": "shadowed", "id": f.id, "target": id}`.
  - Idle branch, after the Sunburst case: `attack_buffer > 0 and backstab_frames > 0`.
    - If the target is alive: face it, wherever it is, then start slot `shadowstep`.
    - Otherwise clear the window and fall through to the plain swing.
  - `_land`: the block test skips the frontal shield when `attacker.slot == "shadowstep"`
    (`Progression.ability(...).ignoresShield`) and the target is not a boss. Wards (`is_warded`) still block.

- [ ] **Step 1: Write the failing tests.**
  - Step 1 Nimue dodges through a forged soldier (frontal shield, standing, facing her): a `shadowed` event; attack
    within 40 frames → she faces the soldier, swing slot `shadowstep`, a `hit`, not `blocked`.
  - Attack 50 frames after: a kit swing.
  - A dodge that passes no enemy: no window.
  - The soldier killed before the press (set hp 0, DEAD): a kit swing (Review Focus 4).
  - At step 0, the same dodge-and-attack is a kit swing that the shield blocks.
  - Against a frontal-block boss (`lineWarden`), the Shadowstep swing is blocked.
- [ ] **Step 2: Run; FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run progression and replays.**
- [ ] **Step 5: Commit** "Progression: Shadowstep, Nimue strikes the back of an enemy she dodged through".

### Task 5: Lantern Trick: Flare

**Files:** Modify: `sim/fighter.gd`, `sim/world.gd` (`_resolve_specials` decoy placement and gone loop, `_hurt`). Test: `_flare`.

**Interfaces:**
- Produces:
  - Decoy fields, set at placement only when the placer is at step > 0:
    - `owner: int = -1` (canon `owner`);
    - `flare: bool = false` (canon `flare`), true when `has(placer, "flare")`.
  - `func _flare(d: Fighter, events: Array) -> void`:
    - every living, awake, non-boss enemy whose position is within `reach` (140) in x and 220 in y, and is not in
      FUSE, DEAD or PHASE_SHIFT (staggering a lit drone would cancel its explosion), enters STAGGERED for `stagger`
      (60) frames, pushed away;
    - emit `{"case": "decoyBurst", "id": d.id, "by": d.owner, "at": centre, "radius": reach}`;
    - set `d.flare = false`.
  - Called:
    - in `_hurt`, after the hit is written back, when the target is a decoy with `flare`;
    - in the decoy-gone loop, when a decoy with `flare` is gone (expired, killed or replaced).

- [ ] **Step 1: Write the failing tests.**
  - Step 2 Nimue places a decoy with a soldier at 100 px and a boss-kind spec at 100 px (use `lastOracle`). The
    soldier strikes the decoy: one `decoyBurst`, the soldier STAGGERED, the boss not.
  - Struck, then left to expire: still exactly one `decoyBurst`.
  - A decoy killed outright (hp set to 1 before the strike): one `decoyBurst`.
  - An untouched decoy expiring: one `decoyBurst` at expiry.
  - At step 1: no `decoyBurst`, and the decoy has `owner == -1` (canon unchanged).
  - The strike path is the real one: the soldier's swing resolved by `w.step`, so `_flare` runs inside
    `_resolve_hits` and staggers the attacker mid-loop; a lit scrapDrone in reach stays in FUSE and explodes.
- [ ] **Step 2: Run; FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run progression and replays.**
- [ ] **Step 5: Commit** "Progression: Lantern Trick: Flare, the decoy bursts when struck or gone".

### Task 6: Switchback

**Files:** Modify: `sim/fighter.gd`, `sim/world.gd` (idle branch special read, `_resolve_specials`). Test: `_switchback`.

**Interfaces:**
- Produces:
  - Fighter fields:
    - `wants_switch: bool` (transient, like `wants_command`; canon only when true);
    - on a decoy, `swapped: bool = false` (canon `swapped`).
  - Idle branch, before the cooldown-0 special read:
    - when `special_buffer > 0`, `has(f, "switchback")` and `standing_decoy(f) >= 0`: clear the buffer and set
      `wants_switch`;
    - this path skips the normal special, so no new decoy.
  - `func standing_decoy(f: Fighter) -> int`: the index of a living decoy with `owner == f.id` and not `swapped`;
    -1 if none.
  - In `_resolve_specials`, before the decoy clocks:
    - refuse, with no event and no state change, when the decoy is not `on_ground`, or when a copy of her placed at
      the decoy's position (on ground) gets a non-zero `eclipse_clear` or `eclipse_escape(copy, 0.0)`;
    - otherwise swap the two positions, zero both `vel.x`, set `swapped = true` and emit
      `{"case": "switched", "id": f.id, "decoy": d.id, "from": old, "to": new}`.
  - Placing a decoy at step 3 also emits `{"case": "switchReady", "by": placer}`.

- [ ] **Step 1: Write the failing tests.**
  - Step 3 Nimue places a decoy, walks 200 px away, presses special at cooldown > 0: she is at the decoy's old x,
    the decoy is at hers, one `switched`.
  - A second press does nothing: no event, positions kept, no new decoy.
  - Decoy in the air (`on_ground = false`, held up): refused, nothing changes, the decoy stays.
  - Decoy on a `bridge` eclipse platform with the swap 30 frames away: refused (Review Focus 2).
  - At step 2: the press with cooldown > 0 does nothing; at cooldown 0 it places a new decoy, as today.
- [ ] **Step 2: Run; FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run progression and replays.**
- [ ] **Step 5: Commit** "Progression: Switchback, Nimue swaps places with her decoy".

### Task 7: Bots and eclipse guards

**Files:** Modify: `sim/autopilot.gd`, `sim/brains.gd` (`partner`), `sim/world.gd` (`_next_link`, the step loop after `Brains.think` for heroes, new helpers). Test: `_bots`, `_eclipse_slots` in `tests/test_progression.gd`.

**Interfaces:**
- Produces:
  - `World.shelter_wanted(f: Fighter) -> bool`, true when all of:
    - `has(f, "shelter")`;
    - the heal is ready;
    - a hero within the heal's range has `shelter_frames == 0`;
    - an awake enemy is in WINDUP of a strike that lands within 12 frames, within its reach plus 40 px of that hero.
  - `World.switchback_wanted(f: Fighter) -> bool`, true when `has(f, "switchback")`, `standing_decoy(f) >= 0` and
    either:
    - an awake enemy stands between her and the decoy, with the decoy more than 80 px away; or
    - awake enemies are within 150 px on both her sides.
  - The autopilot, in `_input_for` after the Riposte press, presses:
    - special when `shelter_wanted` or `switchback_wanted`;
    - attack when `backstab_frames > 0`;
    - attack when the Sunburst window is open (late dodge frames or `sunburst_frames > 0`), she is on the ground,
      and 2+ awake enemies are within 120 px;
    - dodge toward a shielded, non-boss, guarding enemy within 100 px in front, when `has(me, "shadowstep")` and
      the dodge is ready (the spec's "dodges through a shielded enemy, then attacks").
  - Partner brain, before any random draw (Seraphine or Nimue led by AI after a hero switch):
    - attack when `backstab_frames > 0`;
    - attack when the Sunburst window is open and 2+ foes are within 120 px.
  - Step loop: after `Brains.think` for an AI hero at step > 0, and **before** `_navigate` (so its stripping still
    applies), `inp.special = true` when `shelter_wanted` or `switchback_wanted`.
  - `_next_link(f)` also returns the `sunburst` slot (DODGE in the late frames, or `sunburst_frames > 0`) and the
    `shadowstep` slot (`backstab_frames > 0`). `_navigate`'s guard widens from ATTACK to any state where
    `_next_link` is non-null (the remainder counts only in ATTACK). A matching guard goes in the autopilot's
    `input_for` eclipse block: drop the attack when `eclipse_escape(me, extra)` with that swing's `total()` is
    non-zero.

- [ ] **Step 1: Write the failing tests.**
  - `shelter_wanted` true with a slash 10 frames out on an unwarded Caelen; false with no telegraph, or with
    Caelen warded; false at step 1.
  - `switchback_wanted` true with a soldier between Nimue and her decoy 250 px away; false with nothing between.
  - The autopilot on Nimue after a Shadowstep-opening dodge presses attack.
  - Eclipse: an autopilot Seraphine at step 3 on the `bridge` arena with the swap 20 frames away and the Sunburst
    window open does not press attack. A player press still bursts.
  - Eclipse, AI-led: Seraphine and Nimue at step 3 under the partner brain (the player on Orion) fighting a sturdy
    dummy on the `bridge` (slice 1's `_eclipse_chain` shape): 0 drops, as at step 0.
  - Below step 2, `shelter_wanted` and `switchback_wanted` are false, and the partner brain's outputs and RNG state
    at step 0 equal step 1 outside a Shadowstep or Sunburst window.
- [ ] **Step 2: Run; FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Measure use.**
  - Run a throwaway probe (`tests/_use.gd`, deleted after) on cinder_vault, oracles_terrace, corona_stair and heart
    for Seraphine and Nimue at their chapter step, seeds 1–2, sturdy heroes.
  - Every ability (4–9) fires at least once over the set. A gap is a bot bug to fix here, not a ruling.
- [ ] **Step 5: Run progression, eclipse, replays and `test_levels`.**
  - Swift 64/64; step-0 Godot goldens unchanged.
  - eclipse and levels all pass.
- [ ] **Step 6: Commit** "Progression: the bots use Seraphine's and Nimue's abilities; eclipse guards cover the new swings".

### Task 8: Goldens per lead, balance

**Files:** Modify: `tools/record_golden.gd` (`--lead=<kind>`, default caelen; the run id is unchanged for caelen and takes the lead's name otherwise, as it already does). Create: traces in `tests/golden_godot/`. Modify: `docs/balance/2026-11-26-progression-slice1.md` → new `docs/balance/2026-12-02-progression-slice2.md`.

- [ ] **Step 1: Add `--lead` to the recorder.**
- [ ] **Step 2: Record** `--lead=seraphine` and `--lead=nimue`, `--levels=cinder_vault,oracles_terrace,heart --seeds=1,2 --chapter-steps`.
  - Delete any seed-3 traces the recorder adds and drop them from `runs.json`.
  - Replay golden_godot: all match.
- [ ] **Step 3: Commit the goldens alone** "Goldens: Seraphine and Nimue at their chapter step on the Chapter 2-4 boss levels".
- [ ] **Step 4: Prove the goldens pin abilities 4–9.** With a throwaway probe (traces hold only hashes), replay the
  new runs' inputs and count each ability's event; each of 4–9 fires in at least one recorded run. A gap goes back
  to Task 7's bots.
- [ ] **Step 5: Balance.** `tools/balance.gd` also flags `worse?` when a step row loses a win or its lowest HP
  falls below half of step 0's (Seraphine's ward-casting spends her heal). Run it once, after the final review's
  fix pass (Task 10), into `docs/balance/2026-12-02-progression-slice2.md`: header with tool, sha, both rules.
  Commit "Balance report: progression slice 2". Nothing is retuned.

### Task 9: Showing it: hints, effects, flow

**Files:** Modify: `game/game_scene.gd` (`_react` cases), `game/fighter_node.gd` (ward glow), `tests/test_flow.gd`.

**Interfaces:**
- (Flare's event is `decoyBurst`: `flared` already names the Oracle's dazzle, which `_react` draws.)
- Consumes events `warded`, `sheltered`, `shadowed`, `decoyBurst`, `switched`, `switchReady` (Tasks 2–6), and fields
  `shelter_frames` (Task 2).
- Produces:
  - `fighter_node`: a soft gold ring (`Effects.glow`) while `shelter_frames > 0`.
  - `_react`:
    - `sheltered` → `Effects.burst` gold at the hero;
    - `decoyBurst` → `Effects.explosion` at `at` with `radius`;
    - `switched` → `Effects.burst` cyan at both `from` and `to`.
  - The hint matcher already handles `field`, `index` and `slot`. A swing hint without `slot` matches kit swings
    only.

- [ ] **Step 1: Write the failing flow tests.**
  - New Game as Seraphine, beat the Protocol: unlocks names `["Binding Bolt", "Follow-Through"]`.
  - Same for Nimue: `["Shadowstep", "Follow-Through"]`.
  - Nimue at step 1, `_react([{shadowed by her}])` shows "Attack now: Shadowstep" once.
  - Seraphine at step 2, `_react([{warded, by her}])` shows Shelter's hint.
  - `_react` with `sheltered`, `decoyBurst` and `switched` events raises no error.
- [ ] **Step 2: Run** `$G --headless --path . -s tests/test_flow.gd`; FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** flow, then demo smoke: `$G --headless --path . -- --demo --level 23 --smoke 1800` and `-- --level 17 --lead nimue --steps 3 --smoke 600`. No errors.
- [ ] **Step 5: Commit** "Progression: Seraphine's and Nimue's hints and effects".

### Task 10: Docs, review, merge

- [ ] **Step 1: Update docs.**
  - `docs/BACKLOG.md` item 3: slice 2 built.
  - The DRAFT-015 row in `UniverseBible/DECISION_LOG.md`: all 12 in the game.
- [ ] **Step 2: Run the full suite and `test_levels`.**
  - All pass.
  - Push `feat/progression-slice2`.
- [ ] **Step 3: Final whole-branch review on Fable, against this plan's Review Focus.**
  - One fix pass, each fix with a failing test first, and replays after each sim commit.
  - Then Task 8 Step 5 (balance).
  - Report rulings and deferred minors.
- [ ] **Step 4: Open the PR, watch CI, and merge (merge commit) when green.**
  - The creator asked for this: "Ill play when everything is done and merged on main".
- [ ] **Step 5: Memory.** Update `lastlight-godot-port.md` and its index line.
- Not in this plan (still the creator's): slice 1's retune rows, the shockwave redirect, the Interpose hint scope.
