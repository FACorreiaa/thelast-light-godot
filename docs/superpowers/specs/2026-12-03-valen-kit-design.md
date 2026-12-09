# Valen, the Paladin: how he plays (design)

Status: **approved by the creator, 2026-12-03** (DEC-025), with the ability names and card text. Every number is a
starting value until measured.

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
- Holding is the answer to everything. Dodging must still be right when he is surrounded or something falls on him.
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

**Run, jump and dodge are settled as above.** He is slower than anyone the levels were built for, but he clears every gap
and moving platform: the bot finishes every level on his route with these numbers. The levels did not change. The bot did:
for a hero slower than 255 it reckons a shorter jump, less slack on eclipse ground, a long drop off a high ledge (Foundry
Yard), and it does not count on a plate the AI-run lead is only walking over (Still Quarter).

## Hold the Line

**Starting it.** Special, on the ground, off cooldown. In the air the press does nothing and costs nothing. He faces
the way the stick points, or stays as he is. Cooldown 600 frames (10 s) from the press.

**While holding (120 frames, 2 s).** He cannot move, turn, swing or jump. The wall stands at his front edge, from his
feet to 120 units up. He can stop any number of hits, takes no damage, push or slow from them, and the attacker is
**not** staggered.

**The wall is solid to enemies.** Fighters pass through each other today, so a charge would carry an enemy through the
wall and put it behind him. While he holds, an enemy that starts a frame in front of the wall and overlaps its height
cannot cross it: it stops there. Heroes pass freely. This is one port-only check after movement.

**What it stops.** One rule: the source is **beyond the wall** (half his width or more in front of him). An enemy already inside that line when the
hold starts can hit him. Each way a
hero can be hurt or stopped today:

| Source (code) | Stopped? |
|---|---|
| Any swing (`_land`): blades, thrusts, charges, and the long ones, which are swings too: the Sentry's bolt, the Protocol's surge, pulse and beam, the Brute's slam, the Heart's pulse | Yes, when the attacker is beyond the wall |
| An explosion (`_explode`) | Yes, when its centre is beyond the wall |
| What falls or rises under a hero (`_update_strikes`): rain, eruptions, prophecy, and everything lobbed (fire, snares, light) | **No**, for him or for Orion |
| Being dazed (`_dazzle`): the Halo Disciple's flare, the Last Oracle's flare and eclipse | **No** |
| The level's own hazards (`_level_rules`), and falling | **No** |

The third row is simple on purpose. Those strikes are placed on the hero's own position, so a "front" rule would almost
never apply. They are also the reason to dodge out of a hold.

Today `_update_strikes` and `_explode` absorb for any fighter in `GUARD_STANCE` from every side, so Hold the Line must
not use that state. It is a new state. States are hashed by name, so adding one moves no reference run; `STATE_NAMES` and
the match in `_update` must grow with it.

**Covering Orion.** The same rule protects the other hero: the source is beyond the wall, and the other hero is behind
it and overlaps its height. There is no distance limit, so a long beam does not reach past him. It works the same when
the player switched to Orion and the AI runs Valen. The wall is checked before Interpose moves a hit to Orion.

**Orion uses it.** Today the AI partner goes for the nearest enemy and only falls in behind when nothing is near, so he
would rarely be covered. While Valen holds, an AI Orion within 320 units finishes his swing, steps about 60 units behind
Valen and stays until the hold ends. That costs his damage for up to 2 seconds in 10; the balance report shows what it
does to fight length.

**Drawing enemies.** While he holds, enemies within 320 units sideways and 120 in height target him, bosses included.
This goes through `_nearest`, which every enemy brain uses, and through `_lobbed`, which picks its own target. Rain,
eruptions and prophecy aim at every hero and do not change. It does not turn a swing already started.

**What ends it:** time; a dodge; any hit that lands on him; being dazed; leaving the ground (the eclipse can take it);
Answering Light (step 3); being regrouped or falling. The bot and the AI never start a hold on ground the eclipse is
about to take.

## His track (approved, DEC-025)

The shape every hero has: a new move, a special upgrade, a signature move. No stat bumps.

| Step | Name | Card text | Trigger |
|---|---|---|---|
| 1 | Shoulder Through | Dodge into an enemy to knock it off its feet. | The safe frames of a dodge touch an enemy: it is staggered 40 frames and pushed, shield or not. Once per enemy per dodge. Nothing happens to bosses, rooted or armored enemies: no push and no stagger. |
| 2 | Hold the Line: Advance | Walk forward while you hold the line. | Stick forward while holding: he walks at 90, still facing front. He cannot back up or turn, and stops at ledges. |
| 3 | Answering Light | Attack while holding to throw the wall forward. | Ends the hold with a named attack slot, like Riposte: reach 200, 24 damage, a strong push, 45 frames of hitstun. Shields, armor and wards stop it as they stop any swing. |

**Builder's calls after the branch review (2026-12-09), for the creator to confirm.** Shoulder Through does not shorten
a longer stagger already running (a parry's 80 frames are kept), and it leaves a lit Scrap Drone and a boss changing form
alone, as a flare does, so a drone still goes off. A dodge pressed with or just before Hold the Line does not end it.

Before step 3 an attack press while holding does nothing. At step 3 only a press made while holding throws the wall: one
left over from just before it does not. Orion keeps his own track beside Valen, as with any lead.

**Valen and Orion at step 3.** An AI Orion does not Interpose while Valen holds; he is behind the wall. A player
controlling Orion still can.

## AI

- **The bot playing Valen** holds when a swing from beyond the wall is about to land on him or on Orion, or two enemies
  are within 160 in front. It dodges strikes marked under him, and what comes from behind. At step 3 it throws the wall when two
  enemies, or a boss, are in reach.
- **Valen as the AI partner** uses the same rule. His decision comes before any random draw, and only for a hero whose
  special is Hold the Line, so no existing run changes.
- **Builder's calls after the review:** the bots do not hold in or beside a hazard that is on or comes on within the
  hold, and do not Advance into one, nor onto eclipse ground that goes before the hold ends and they can get off. Enemies
  behind solid rock and training dummies do not count as a crowd to hold against; a swing still counts, since rock does
  not stop swings. An AI Orion only leaves to the wall what the wall covers him from: in front of it or below it, he
  defends himself as usual.

## How it looks

Code-drawn like the others: heavy plates, a cloak, a long sword, in the Dawnfaith's ivory and gold. The wall is a tall
pane of warm light at his front edge that flashes where it is hit, and it must not look like Orion's guard or
Seraphine's Shelter ring. The creator judges the pixels.

**Canon:** Valen can call on the Light, as Seraphine does (WC-030), and it protects (WC-029).

## Reaching him before the story exists

- `--lead valen` plays Seraphine's route, with `--level` and `--steps` as for any lead. The route lookup in
  `game/game_scene.gd` and `tools/balance.gd` indexes by lead, so it needs an alias.
- **No story scenes play for him.** Lines follow the *saved* lead, not `--lead`, and Nimue's Chapter 4 lines have no
  condition of their own, so he would speak as someone else.
- **Nothing is saved or forgotten:** neither `progress.cfg` nor `story.json` (which is written at launch, when a level's
  scenes are forgotten). The player's own run is untouched.
- He is not in `index.json`'s `route` or `factions`, because the tests ask for story lines for every lead listed there.

## Constraints

- The simulation stays deterministic: the bans in `tools/check_sim.sh` hold, and new fighter fields enter the state hash
  only when set.
- Valen's entry in `data/tuning.json` is port-only, like the Mason's and the Heart's. The Swift entries do not change.
- `sim/tuning.gd` is generated by `tools/gen_tuning.py`: edit the JSON and regenerate.
- The hard-coded lists of heroes need him: `sim/fighter.gd:324`, the cases in `game/fighter_node.gd`, and the lead loops
  in `tools/balance.gd`, `tests/test_eclipse.gd`, `tests/test_levels.gd` and `tests/test_progression2.gd`.
- `Fighter.holding` already means "holding a plate". Use another name.

## How we know it works

- A test for every row of the "What it stops" table, from in front and from behind, for Valen and for Orion, and one for
  a charge stopped at the wall.
- A test for each way a hold ends, and for each ability with and without its step.
- The bot finishes every level as Valen at the chapter's step. New reference runs are recorded for him; none of the
  existing 96 moves.
- The balance report gets his rows: wins, health left and fight length for every boss, beside the other leads.
- The creator plays him.

## Left to the builder

Hitbox details of the wall's drawing, sounds (from the existing set), pose timing, and the bot's exact thresholds.
