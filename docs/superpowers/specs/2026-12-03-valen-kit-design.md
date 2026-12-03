# Valen, the Paladin: how he plays (design)

Status: for the creator's approval (2026-12-03). Ability names and card text are PROPOSED (DRAFT-016). Every number
is a starting value until measured.

## Intent

Valen is the fifth playable hero and the first who wins by standing still. The three leads today survive by dodging;
his roles in the art are Tank and Protect, so he survives by choosing where to stand, and he keeps Orion alive. A
machine-hunter shielding a machine is his story told in play.

## Decided with the creator (DEC-024, 2026-12-03)

- **He is a second Dawnfaith lead** (option A): choose the Dawnfaith, then Seraphine or Valen. He plays all four
  chapters with Orion as his partner.
- **His special is Hold the Line** (option A): he plants himself for about two seconds, nearby enemies turn on him,
  and a wall of light stops every hit from the front, including hits meant for Orion when Orion is behind him. Hits
  from behind still land.
- More health than anyone, the slowest runner, a short dodge, slow heavy swings.

## Two specs

1. **This one: the kit.** Moves, special, track, AI, drawing, tests. Playable with `--lead valen`, not in the menus.
2. **Later: the story.** His opening, his lines in every chapter, his epilogue, and the Seraphine-or-Valen choice. Why
   a machine-hunter starts out beside Orion is UNKNOWN and is decided there.

## Goals, non-goals, anti-goals

**Goals**
- A player can tell within one fight that he is not Caelen with more health.
- Where he stands and which way he faces matter on every Hold.
- The bot finishes every level of all four chapters as Valen.
- All 64 Swift and 32 Godot reference runs replay unchanged.

**Non-goals:** menus, story lines, new levels, art beyond the code-drawn style.

**Anti-goals**
- Holding is the answer to everything. Dodging must still be right when he is surrounded or hit from above.
- Hold the Line feels like Adapt. Orion takes one hit and strikes back; Valen takes many and gives nothing back until
  step 3.
- A second health bar on the wall, a stamina meter, or a new button.

## Approaches considered

| Approach | Trade-off |
|---|---|
| **Hold the Line** (picked) | Active, and the only one that protects someone else. Must be kept apart from Adapt. |
| Always guarding | Simplest, but standing still beats many enemies, so it needs a guard meter. |
| Unstoppable | Aggressive, but it rewards ignoring attacks and protects no one. |

## Body and sword (starting values)

| | Valen | For comparison |
|---|---|---|
| Health | 130 | Caelen 100, Seraphine 90, Nimue 85 |
| Run speed | 235 | Seraphine 255, the slowest today |
| Jump speed | 660 | the same as Caelen and Seraphine |
| Size | 40 x 88 | Caelen 36 x 84 |
| Dodge | 14 frames at 480, safe on frames 1-8, cooldown 34 | Caelen 16 at 560, safe 1-11, cooldown 24 |
| Parry window | 6 | Caelen 8, the others 6 |

Two swings (windup / active / recovery, damage, reach): **7/5/16, 14, 80** and **10/6/26, 26, 92**. Alone that is
slightly less damage over time than Caelen; each swing reaches further and knocks back harder.

**Run, jump and dodge are provisional.** He is slower than anyone the levels were built for, so he may not clear every
gap or moving platform. "The bot finishes every level as Valen" settles the numbers. If he cannot, his numbers change;
the levels do not.

## Hold the Line

**Starting it.** Special, on the ground, off cooldown. In the air the press does nothing and costs nothing. He faces
the way the stick points, or stays as he is. Cooldown 600 frames (10 s) from the press.

**While holding (120 frames, 2 s).** He cannot move, turn, swing or jump. A dodge ends it early. A hit from behind lands
in full and ends it. Otherwise it runs out.

**What the wall stops.** It stands at his front and is as tall as he is. There is no limit on how many hits it stops, he
takes no damage or push from them, and the attacker is **not** staggered. Each way a hero can be hurt today:

| Source (code) | Stopped? | "Front" is measured from |
|---|---|---|
| A swing, thrust or bolt (`_land`) | Yes | the attacker's position |
| An explosion (`_explode`) | Yes | the centre of the blast |
| Shockwaves, pillars, lobbed things, beams (`_update_strikes`) | Yes, when its centre is more than 20 units in front of him | the centre of the strike |
| A strike that comes down on him or Orion (centre within 20 units) | **No** | |
| The level's own hazards (`_level_rules`) | **No** | |
| The Oracle's flare and eclipse (`_dazzle`) | **No**: it dazes, it is not a hit | |
| Falling | **No** | |

A stopped strike also loses its slow. Today `_update_strikes` and `_explode` absorb for any fighter in `GUARD_STANCE`
from every side, so Hold the Line must not use that state. It is a new state, added at the **end** of `Fighter.St` so
that no existing number moves.

**Covering Orion.** A hit on the other hero is stopped when all of these hold:
- Valen is holding,
- the source is in front of Valen and the other hero is behind him,
- they are within 160 units sideways and 120 in height of each other.

Today's hazards and falls are excluded for Orion too. It works the same when the player switched to Orion and the AI
runs Valen.

**Drawing enemies.** While he holds, every enemy within 320 units sideways and 120 in height targets him, bosses
included (decoys already lure bosses, through the same `_nearest` function). A decoy in range still wins over him. It
ends with the hold, and does not cancel a swing already started.

## His track (PROPOSED, DRAFT-016)

The shape every hero has: a new move, a special upgrade, a signature move. No stat bumps.

| Step | Name | Card text | Trigger |
|---|---|---|---|
| 1 | Shoulder Through | Dodge into an enemy to knock it off its feet. | The safe frames of a dodge touch an enemy: it is staggered 40 frames and pushed. Once per enemy per dodge. Bosses, rooted and armored enemies are not moved. |
| 2 | Hold the Line: Advance | Walk forward while you hold the line. | Stick forward while holding: he walks at 90, still facing front. He cannot back up or turn, and stops at ledges. |
| 3 | Answering Light | Attack while holding to throw the wall forward. | Ends the hold. Everyone within 200 in front takes 24 damage and is pushed; non-bosses are staggered 45 frames. |

Before step 3 an attack press while holding does nothing. Orion keeps his own track beside Valen, as with any lead.

**Valen and Orion at step 3.** Interpose brings Orion to guard at the lead's side. With Valen already holding and the
hit coming from the front, Orion does not Interpose.

## AI

- **The bot playing Valen** holds when a swing or strike is about to land from the front and either Orion is behind him
  or two enemies are within 160. It dodges what comes from above or behind. At step 3 it throws the wall when two
  enemies, or a boss, are in reach.
- **Valen as the AI partner** uses the same rule. His decision comes before any random draw, and only for a hero whose
  special is Hold the Line, so no existing run changes.

## How it looks

Code-drawn like the others: heavy plates, a cloak, a long sword, in the Dawnfaith's ivory and gold. The wall is a tall
pane of warm light at his front edge that flashes where it is hit, and it must not look like Orion's guard or
Seraphine's Shelter ring. The creator judges the pixels.

**Canon:** WC-029 says the Light Seraphine calls on protects. That Valen can call on it as well is gameplay, not canon,
until the creator says otherwise.

## Reaching him before the story exists

- `--lead valen` plays Seraphine's route, with `--level` and `--steps` as for any lead.
- **No story scenes play for him.** The lines fall back from lead to lead, and Nimue's Chapter 4 lines have no condition
  of their own, so Valen would speak as Nimue.
- **Nothing is saved.** `--lead` writes the save today, and a later start from the menu would then resume as Valen.
- He is not in `index.json`'s `route` or `factions`, because the tests ask for story lines for every lead listed there.

## Constraints

- The simulation stays deterministic: the bans in `tools/check_sim.sh` hold, and new fighter fields enter the state hash
  only when set.
- Valen's entry in `data/tuning.json` is port-only, like the Mason's and the Heart's. The Swift entries do not change.
- The hard-coded lists of heroes need him: `sim/fighter.gd:324`, the kind lookup in `sim/tuning.gd`, the cases in
  `game/fighter_node.gd`, and the lead loops in `tools/balance.gd` and `tests/test_eclipse.gd`.

## How we know it works

- A test for every row of the "What the wall stops" table, from the front and from behind, for Valen and for Orion.
- A test for each way a hold ends, and for each ability with and without its step.
- The bot finishes every level as Valen at the chapter's step. New reference runs are recorded for him; none of the
  existing 96 moves.
- The balance report gets his rows: wins, health left and fight length for every boss, beside the other leads.
- The creator plays him.

## Left to the builder

Hitbox details of the wall's drawing, sounds (from the existing set), pose timing, and the bot's exact thresholds.
