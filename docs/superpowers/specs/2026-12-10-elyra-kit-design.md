# Elyra, the Engineer: how she plays (design)

Status: **DRAFT for the creator** (DRAFT-018). Every number is a starting value until measured. Ability names and
card text are PROPOSED.

## Intent

Elyra is the sixth playable hero and the first who wins by changing who is fighting whom. Her roles in the art are
Control and Debuff. The others win by dodging, countering, healing or standing firm; she wins by taking a machine out
of the enemy's hands for a few seconds. She believes the AI can be corrected rather than destroyed (cast sheet,
PROPOSED), and Rewire is that belief played: fix it, don't break it.

## Decided with the creator (DEC-027, 2026-12-10)

- **She is a second Foundry lead** (picked "Second Foundry lead"): New Game → The Foundry → Caelen or Elyra. She plays
  all four chapters with Orion as her partner. The hero-pick screen built for Valen is reused.
- **Her special is Rewire** (picked "A. Rewire"): she hacks the nearest machine enemy, and for about 4 seconds it stops
  attacking heroes and turns on its own side. On a boss it only cancels the attack in progress.

## Two specs

1. **This one: the kit.** Moves, special, track, AI, drawing, tests. Playable with `--lead elyra`, not in the menus.
2. **Later: the story.** Her opening, her lines in every chapter, her epilogue, and the Caelen-or-Elyra choice. Why
   she walks with Orion, when her page sets her against him at first, is UNKNOWN and is decided there.

## The gap this draft has to close: people

Rewire was approved for machines. The bestiary lists the Foundry's four common and elite kinds as machines
(`Bestiary/Foundry.md`); the Lantern Cities' and the Dawnfaith's are people (the Dawnfaith's "are believers, not
monsters"). Calling the Ratborn people is this draft's reading (PROPOSED). By that split, the levels on her route
(Caelen's) hold machines only in Chapters 1 and 4:

| Chapter | Machines (Scrap Drone, Forged Soldier, Sentry Core, Dogma Frame) | People |
|---|---|---|
| 1 The Foundry | every level but the two boss rooms; the Warden and the Protocol call machines | none |
| 2 The Lantern Cities | **none** | Ratborn, Lantern Gunners, Smuggler Brutes, Night Weavers; both bosses call Ratborn |
| 3 The Dawnfaith | **none** | Zealots, Radiant Acolytes, Solar Guards, Halo Disciples; the Oracle calls Zealots |
| 4 The Eclipse Engine | every level but the two boss rooms; the Mason and the Heart call Scrap Drones | none |

Without an answer her special does nothing for half the game. **Question 1 for the creator:**

| Option | What Rewire does to a person | Trade-off |
|---|---|---|
| **A. Jolt (recommended)** | Her charge shocks them: for 3 seconds they cannot start an attack, but they still move and can be hit | Control everywhere, and not mind control. A shock to the body, so it says nothing about technology stopping the Light or magic (DEC-001). Weaker than turning a machine, so Chapters 1 and 4 stay her best ground |
| B. Turn them too | Same as a machine | Simplest, but it says a Foundry engineer can turn a person's will. A large world claim |
| C. Nothing | The press finds no target | Honest to "machines only", but she has no special for two chapters |

The rest of this draft assumes **A**.

## Goals, non-goals, anti-goals

**Goals**
- A player can tell within one fight in the Foundry that she is not Caelen with a gadget.
- Who she rewires, and when, matters: a turned Sentry in the middle of a pack is worth more than a turned drone alone.
- The bot finishes every level of all four chapters as Elyra.
- All 64 Swift and 42 Godot reference runs replay unchanged.

**Non-goals:** menus, story lines, new levels, art beyond the code-drawn style.

**Anti-goals**
- Rewire plays like **Nimue's decoy**. The decoy is a target that draws enemies; a rewired machine is a fighter that
  hits them. It must deal damage of its own, and it must not draw enemies more than any hero does.
- Rewire plays like **Caelen's mark**. The mark changes what a hero's hits do to one enemy; Rewire changes whose side
  the enemy is on. Nothing about how heroes hit changes.
- Turned machines that win fights alone. Four seconds, one target (two at step 2), and a 12-second cooldown.
- A second health bar, a charge meter, or a new button.

## Approaches considered (special, DEC-027)

| Approach | Trade-off |
|---|---|
| **Rewire** (picked) | Plays her belief. Costs the most: a fighter must change sides for a while without the sim's teams changing |
| Jammer field | Cheaper: a dropped zone that slows and stops attacks. Place matters, but it says nothing about her |
| Overload pulse | Simplest: a stun around her. Too close to Nimue's Flare |

## Body and tool (starting values)

| | Elyra | For comparison |
|---|---|---|
| Health | 90 | Caelen 100, Seraphine 90, Nimue 85, Valen 130 |
| Run speed | 265 | Caelen 270, Seraphine 255 |
| Jump speed | 670 | Caelen 660, Nimue 700 |
| Size | 34 x 84 | Caelen 36 x 84 |
| Dodge | 16 frames at 540, safe on frames 1-10, cooldown 26 | Caelen 16 at 560, safe 1-11, cooldown 24 |
| Parry window | 6 | Caelen 8, the others 6 |

She fights with a charged tool, not a sword. Two swings (windup / active / recovery, damage, reach):
**3/4/12, 9, 70** (a jab) and **6/4/18, 15, 110** (a thin arc that reaches further). Less damage than Caelen; she
makes up for it with whoever she turns.

## Rewire

**Starting it.** Special, off cooldown, on the ground or in the air. Reach is 280 units sideways and 120 in height.
It takes the nearest non-boss enemy in reach, in front first, then behind. Only when no other enemy is in reach does
it take a boss, and only a boss winding up an attack. If nothing qualifies the press does nothing and costs nothing.
Cooldown 720 frames (12 s) from a press that lands.

**On a machine (Scrap Drone, Forged Soldier, Sentry Core, Dogma Frame), not a boss: turned for 240 frames (4 s).**
- Its brain sees the other enemies as its foes and the heroes as its allies. It attacks the nearest enemy as it would
  attack a hero, with its own moves, damage and timing.
- Its swings, bolts and blasts hit enemies and pass through heroes. A lit Scrap Drone that goes off hurts enemies
  only.
- Heroes' hits, Orion's included, pass through it. The player cannot kill it by accident.
- Other enemies treat it as a foe: they may turn and fight it. It can die.
- A Dogma Frame's ward stops covering enemies while it is turned. It does not ward heroes.
- When the time is up it goes back to its side. A swing it started while turned finishes on the side it started on.
- It still counts as an enemy for anything that waits for "all enemies down" (gates, wave clears). A level cannot be
  cleared by turning its last machine.
- It still counts as its boss's help: a boss that calls help "when alone" (the Warden, the Lamplighter, the Mason, the
  Heart) does not call again because its help was turned, and turned help still fills the Protocol's cap. Rewire
  cannot farm summons.
- Its hits on enemies deal the attack's own damage. The scale that softens hits on heroes does not apply, enemies do
  not parry, and Shelter does not come into it.

**On a person, not a boss (if option A): jolted for 180 frames (3 s).** It cannot start an attack. A swing
already started finishes. It moves, blocks and can be hit as usual. Nothing changes sides.

**On a boss: the attack it is winding up is cancelled**, and it goes back to choosing. An attack already striking, a
boss changing form, or a boss already staggered is left alone, and the press still costs the cooldown. Bosses are
never turned or jolted.

**What ends a rewire early:** the machine dies, Elyra dies, or she is regrouped. Being hit does not end it.

**How it fits the sim.** A turned machine keeps `team == "enemy"`, so nothing that counts enemies changes. A new
timed field decides which sides oppose each other: two fighters oppose when their teams differ and neither is turned,
or when exactly one of two enemies is turned. Every place that checks `team != team` for hitting or targeting asks
that question instead. With nothing turned the answer is the same as today, so no reference run moves.

## Her track (PROPOSED names and card text, DRAFT-018)

The shape every hero has: a new move, a special upgrade that changes behaviour, a signature move. No stat bumps.

| Step | Name | Card text | Trigger and effect |
|---|---|---|---|
| 1 | Tether | A last swing ends your chain and pulls what it hits to you. | Attack during the second swing's chain window: starts the `finisher` slot, a long thin line (reach 180, 12 damage) that pulls the first enemy hit to just in front of her. Bosses, rooted and armored enemies take the damage and are not pulled. |
| 2 | Rewire: Relay | Your rewire takes a second enemy nearby. | The same press also rewires (or jolts) the nearest other non-boss enemy within 200 units of the first. A boss is never the second. One → two. |
| 3 | Overclock | Special while a machine is turned: it fights twice as hard, then burns out. | A second special press during a rewire: every machine she has turned (two at step 2) attacks with no gap between attacks and deals double damage for 90 frames, then is destroyed. On a jolted person instead: a second shock, 10 damage and 60 frames of stagger. The cooldown starts again from this press. |

Plainly: Overclock kills the machine. In play that is no loss, since a machine that goes back fights her again; its
cost is time, because the 12-second cooldown starts over. Its other cost is the story's: the engineer who wants to fix
the machines uses one up. That is the question on her page, "how long can practical optimism last when every
alternative has a cost?", and the creator may prefer to leave it out (question 2).

**Before step 3** a special press during a rewire does nothing. **Orion** keeps his own track beside her, as with any
lead.

## AI

- **The bot playing Elyra** rewires when a machine is in reach and two or more enemies are within 320 units, or when a
  boss is winding up an attack that will reach her or Orion. At step 2 it prefers a first target with another enemy
  near. At step 3 it overclocks when the turned machine is fighting and the rewire has under 2 seconds left. It does
  not rewire a lone training dummy.
- **Elyra as the AI partner** (when the player switches to Orion) uses the same rule. Her decision comes before any
  random draw, and only for a hero whose special is Rewire, so no existing run changes.
- **An AI Orion** never targets a turned machine.

## How it looks

Code-drawn like the others: silver hair, dark technological armour, cyan energy (all from the art). Her tool is a short
rod with a cyan arc at its tip. A turned machine is outlined in cyan and its eye light turns cyan; a jolted person
shows cyan sparks. It must not look like Caelen's mark or Seraphine's gold. The creator judges the pixels.

## World claims (Question 3)

- **That a Foundry engineer can turn the Foundry's machines for a few seconds.** It supports her belief that the AI can
  be corrected, and it raises a question: if one engineer can do it, why has no one turned the Engine? Recommended:
  **gameplay, not canon**, like the other kits, so nothing in the bible changes.
- If option A: that her charge can shock a person. Also recommended as gameplay, not canon.

## Reaching her before the story exists

- `--lead elyra` plays Caelen's route, with `--level` and `--steps` as for any lead, through `PREVIEW_LEADS` in
  `game/game_scene.gd` (`{"elyra": "caelen"}`).
- No story scenes play for her and nothing is saved, as for Valen before his story.
- She is not in `index.json`'s `route` or `factions` until her story spec.

## Constraints

- The simulation stays deterministic: the bans in `tools/check_sim.sh` hold, and new fighter fields enter the state
  hash only when set.
- Her entry in `data/tuning.json` is port-only. The Swift entries do not change. `sim/tuning.gd` is generated by
  `tools/gen_tuning.py`.
- The hard-coded hero lists need her (as for Valen: `sim/fighter.gd`, `game/fighter_node.gd`, `tools/balance.gd` and the
  lead loops in the tests).
- Which kinds are machines is a list in the data, not a check on names scattered through the code.

## How we know it works

- A test per row of Rewire: machine, person, boss winding up, idle boss (free), out of reach, in the air, target priority; that a turned machine's hits land on
  enemies and pass through heroes, and heroes' hits pass through it; that it goes back at 240 frames; that a level's
  last machine turned does not clear it; that a boss does not call help again; each way it ends early.
- A test for each ability with and without its step.
- The bot finishes every level as Elyra at the chapter's step. New reference runs are recorded for her; none of the
  existing 106 moves.
- The balance report gets her rows beside the other leads.
- The creator plays her.

## Questions for the creator

1. **Rewire on people:** A (jolt, recommended), B (turn them too), or C (nothing)?
2. **The three abilities:** are Tether, Rewire: Relay and Overclock, with the card text above, fine? Overclock kills the
   machine it was meant to fix; keep it, or ask for another step 3.
3. **World claim:** gameplay, not canon (recommended)?
4. **The design as a whole**, including heroes' hits passing through a turned machine.

## Left to the builder

The exact pull distance, sounds (from the existing set), pose timing, the bot's thresholds, and how a turned Sentry
Core (rooted) and a turned Dogma Frame choose what to do with no foe in reach (stand still).
