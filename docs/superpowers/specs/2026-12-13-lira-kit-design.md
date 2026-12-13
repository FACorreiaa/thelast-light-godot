# Lira, the Scholar: how she plays (design)

Status: **approved by the creator, 2026-12-13** (DEC-032): the names and card text ("Approve all"), her reading as
gameplay, not canon ("Gameplay only (Recommended)"), and the design as a whole ("Approve, build it"). Every number is a
starting value until measured.

## Intent

Lira is the seventh playable hero and the first whose special can fail. Her roles in the art are Buff and Strike. The
others press a button and get something; she has to find a second of quiet in the middle of a fight, and what she gets
for it makes both heroes better. Her quote is "Faith without understanding is just fear." (ART): she stops to read
when everyone else would swing.

## Decided with the creator (DEC-031, 2026-12-13)

- **Her special is Recite** (picked "A. Recite (Recommended)"): she stops and reads for about a second. If nobody hits
  her, she and Orion strike harder and faster for about 6 seconds. If she is hit, the reading is lost.
- **She is a third Dawnfaith lead** (picked "Third Dawnfaith lead (Recommended)"): New Game → The Dawnfaith →
  Seraphine, Valen or Lira, through all four chapters with Orion as her partner.

## Two specs

1. **This one: the kit.** Moves, special, track, AI, drawing, tests. Playable with `--lead lira`, not in the menus.
2. **Later: the story.** Her opening, her lines, her epilogue, and the third card on the Dawnfaith's hero pick.

## Goals, non-goals, anti-goals

**Goals**
- A player can tell within one fight that the question she asks is "when can I stop?", not "who do I hit?".
- Losing a reading hurts enough to notice and little enough to try again in the same fight.
- Playing Orion to protect her while she reads is a real way to play.
- The bot finishes every level of all four chapters as Lira.
- All 64 Swift and 52 Godot reference runs replay unchanged.

**Non-goals:** menus, story lines, new levels, art beyond the code-drawn style.

**Anti-goals**
- Recite plays like **Caelen's mark**. The mark makes one enemy take more; Recite makes two heroes give more.
- Recite plays like **Valen's hold**. He is safe while he stands still; she is in danger while she does.
- Recite plays like **Seraphine's heal**. It restores nothing and protects nobody.
- A reading so safe that it is a routine before every fight, or so risky that a player stops trying.
- A charge meter, a second health bar, or a new button.

## Approaches considered (special, DEC-031)

| Approach | Trade-off |
|---|---|
| **Recite** (picked) | The only special that can fail. The player has to make the opening |
| Open Page: a circle that makes heroes in it stronger | Safer, but close to how Valen plays, by holding ground |
| Proof: study one enemy, then strike it hard | All strike, little buff, and close to Caelen's mark |

## Body and stave (starting values)

| | Lira | For comparison |
|---|---|---|
| Health | 90 | Seraphine 90, Elyra 90, Caelen 100, Nimue 85, Valen 130 |
| Run speed | 258 | Seraphine 255, Elyra 265, Caelen 270 |
| Jump speed | 660 | Seraphine 660 |
| Size | 34 x 84 | Elyra 34 x 84 |
| Dodge | 16 frames at 540, safe on frames 1-10, cooldown 26 | the same as Elyra's |
| Parry window | 6 | Caelen 8, the others 6 |

She fights with a long ceremonial stave. Two swings (windup / active / recovery, damage, reach): **5/4/16, 12, 84** (a
thrust) and **8/5/22, 19, 96** (an overhead). Slower to start than Elyra and heavier. A full chain does 31 damage in
about 42 frames, the same rate as Elyra's (24 in 33) and about two thirds of Caelen's (44 in 41).

**What the reading buys her, worked out on paper.** While lifted she is a little ahead of Caelen's rate (40 in 35). Over
a whole cycle, with every reading finished and swinging all the time, she does about four fifths of his (a little more
with Read On), and that is before his mark. The rest of her worth is in Orion, who is lifted too. She has no heal, no
control and no shield, so she may be the hardest lead to finish the game with. Elyra, at the same base rate, won 7 of 10
at the Cloister Gate without abilities. The balance report will say; per DEC-030 that alone is no reason to ease her.

## Recite

**Starting it.** Special, off cooldown, on the ground, **with an awake enemy near**: within 520 units, the distance at
which enemies wake. Otherwise the press does nothing and costs nothing. Without this rule she could read in safety
outside every room and walk in already lifted, and there would be no opening to make.

**Reading: 60 frames (1 second).** She stands still and cannot attack or jump. Hits land on her as usual, with full
damage. It ends early, and the reading is **lost**, when:
- she is hit, by an enemy or a hazard;
- she dodges (the player's way out);
- the ground under her goes;
- she is left so far behind that the game brings her back beside the other hero.

A lost reading gives nothing and costs a **short cooldown, 180 frames (3 s)**. So a mistake costs a few seconds, not the
fight.

**Finishing it lifts her and Orion for 360 frames (6 s)**, wherever he is in the room, if he is with her and standing:
- **Harder:** their swings do 1.3 times the damage: every swing, ability swings and Orion's Adapt counter included, but
  not Last Word, which spends the lift. It multiplies with a stagger's bonus.
- **Faster:** the recovery after each of their swings is a third shorter. Windup and the parry window do not change, so
  timing a player has learned still holds. In a chain, swings already run into each other, and a
  dodge can already cut a recovery short, so this shows at the end of the chain: her full chain goes from about 42
  frames to 35. An AI Orion's pauses
  between attacks are a third shorter too.

The cooldown is **720 frames (12 s) from the moment the reading finishes**, so without abilities the lift is up at most
half the time. A second reading never stacks; it starts the time again.

**Switching heroes while she reads does not stop her.** The player can start the reading, switch to Orion, and keep the
enemies off her. Left to herself she **reads to the end**: she does not dodge or break off, as a partner normally would,
because the player has taken on guarding her. The lift stays on both whoever is in hand. If one of them falls, the other
keeps it.

## Her track (approved, DEC-032)

The shape every hero has: a new move, a special upgrade that changes behaviour, a signature move. No stat bumps.

| Step | Name | Card text | Trigger and effect |
|---|---|---|---|
| 1 | Turn the Page | A last sweep ends your chain and throws enemies back. | Attack during the second swing's chain window: the `finisher` slot, a wide sweep (reach 100, 14 damage, the strongest push in the game on one side). It makes the room she needs to read. Bosses, rooted and armored enemies take the damage and stay put. |
| 2 | Recite: Read On | Special again while reading: read on for a longer lift, or lose it all. | A second press during the reading (from its 15th frame) adds 45 frames to it. Finished, the lift lasts 540 frames (9 s) instead of 360. Hit at any point, including the last 45 frames, and all of it is lost. |
| 3 | Last Word | Special while the lift holds: end it in one heavy blow. | Ends the lift on both heroes for one overhead strike: 20 damage plus 1 for every 12 frames of lift left (50 right after a normal reading, 65 after Read On, 20 at the very end). Bosses included. The 12-second cooldown starts again from this press. |

**How big Last Word is.** The largest ability hit today is Caelen's Riposte, 26, so this is about twice that, once per
reading. Boss health runs from 360 (the Sworn Spear) to 900 (the Last Oracle): 50 is 6 to 14 percent of a boss, and 75 on
a staggered one is 8 to 21. After Read On it is 7 to 18, or 11 to 27 staggered. A boss still stops at each change of
phase, so it can never skip one. For comparison, six seconds of lift are worth up to about 150 extra damage to a player
who never stops swinging, so holding on is better when there is room to fight, and the blow is better when there is not.

Every special press made while she reads is used up by the reading. One made too late for Read On does not fire Last
Word by accident.

Read On is the same question as Recite, asked again while she is already in danger. Last Word is the Strike half of her
roles: spend it all at once, or keep six seconds of a better pair.

**Before step 3** a special press while the lift holds does nothing. **Orion** keeps his own track beside her.

## AI

- **The bot playing Lira** reads when there is a fight to read for and time to finish: an awake enemy within 520 units,
  none within about 220 that is free to act (a staggered one does not count), and no hazard or vanishing ground under
  her. At step 2 it reads on only when that is still true at the press. At step 3 it uses Last
  Word on a staggered boss, or on the last enemy near, or when under 1 second is left and an enemy is in reach.
- **Lira as the AI partner** (when the player switches to Orion) uses the same rule, decided before any random draw, and
  reads to the end once she has started.
- **An AI Orion, while she reads,** fights whichever enemy is nearest to her, not to him. His Interpose (step 3) already
  dodges to her side for a swing about to land; it works here unchanged.
- Nothing changes for a hero whose partner is not reading, so no existing run moves.

## How it looks

Code-drawn like the others: red hair, ceremonial clothing in the Dawnfaith's ivory and gold, and lines of text as her
mark (all from the art). Reading: an open page in front of her and short lines of light rising from it, filling up over
the second, so the player can see how long is left. Lifted heroes carry a few of those lines around them, fading as the
time runs out. It must not look like Seraphine's Shelter (a gold ward) or Valen's wall. The creator judges the pixels.

On the HUD the special reads RECITE.

## World claim (decided, DEC-032)

- That Lira's reading makes her and a machine strike harder and faster: **gameplay, not canon**, as for
  Elyra's Rewire. Her magical specialities are UNKNOWN on her page and stay so. Nothing on screen says what she reads,
  whether it is magic, the Light or only courage, or why it works on Orion.

## Reaching her before the story exists

- `--lead lira` plays Seraphine's route through `PREVIEW_LEADS` in `game/game_scene.gd` (`{"lira": "seraphine"}`). No scenes
  play for her and nothing is saved.
- She is not in `index.json`'s `route` or `factions`, and not on the hero pick, until her story spec.

## Constraints

- The simulation stays deterministic: the bans in `tools/check_sim.sh` hold, and new fighter fields enter the state hash
  only when set.
- Her entry in `data/tuning.json` is port-only. The Swift entries do not change. `sim/tuning.gd` is generated by
  `tools/gen_tuning.py`.
- The hard-coded hero lists need her (as for Elyra), and so do the per-hero screens found missing for Elyra: the name
  colour in `game/dialogue_view.gd` and the special's name in `GameScene.special_name`.

## How we know it works

- A test per rule of Recite: on the ground, in the air, with no awake enemy near (free), finished, and lost each way
  (enemy, hazard, dodge, ground, brought back), with the right cooldown each time; the damage and recovery of both
  heroes while lifted and after; the parry window unchanged; no stacking; switching to Orion mid-reading, with her reading to the
  end; a late special press not firing Last Word; one hero falling.
- A test for each ability with and without its step.
- The bot finishes every level as Lira at the chapter's step. New reference runs are recorded for her; none of the
  existing 116 moves.
- The balance report gets her rows, with readings finished and lost per fight. If the bot loses most of them or almost
  none, the report says so: both are failures of the idea. Per DEC-030 ("Harder = better") a hard fight is not a reason
  to ease her.
- The creator plays her.

## Decided with the creator (DEC-032, 2026-12-13)

1. **The names and card text:** approved as written.
2. **The world claim:** gameplay, not canon.
3. **The design as a whole:** approved, "build it", with the three rules added in this draft: she can only read with an
   awake enemy near, a lost reading costs 3 seconds, and the player can switch to Orion to guard her while she reads to
   the end.

## As built (2026-12-13)

No approved number changed. What was left open, or found while building:

- **Turn the Page** throws about 100 units on the ground, in the air and off a ledge alike, and stuns for 40 frames.
  Ordinary knockback moves an enemy only about 50, so it is a throw of its own. It also throws a staggered enemy (a
  longer stagger is kept) and one with poise mid-swing. A front shield blocks it; a lit drone still goes off.
- **Read On** is accepted from the 15th frame of the reading to its last.
- **A training dummy counts as an awake enemy**, so she can practise beside one (there is one in the Foundry Yard).
- **An AI Lira spends Last Word only in the lift's last second.** Her blow does 0.6 damage as a partner, and using it
  early would take the lift off the player's Orion.
- **The bots read only for someone they could fight from where they stand.** Reading for a soldier a step above gave it
  time to take the edge, and the bot then could not get past it (the Corona Stair).
- **The autopilot, playing Lira,** does not press the next swing from the air over eclipse ground. Her second swing is
  long enough that the ground went before it ended. The other heroes' recorded runs do press there, so they keep to it.

## Left to the builder

The push distance of Turn the Page, sounds (from the existing set), pose timing, the bot's exact thresholds, how the
shorter recovery is counted in frames, and how early in the reading a Read On press is accepted.
