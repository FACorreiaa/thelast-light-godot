# Xaj, the Broker: how he plays (design)

Status: **approved by the creator, 2026-12-16** (DEC-034), by delegation: "continue and go with your recommended
defaults after advising with Fable". Every choice below is the recommended default, drafted after a Fable review of
the earlier kits, the tuning data and the sim. The creator has not seen the names, the card text or the numbers;
they were taken as defaults under that instruction, and the creator keeps the verdict on all of them. Every number is
a starting value until measured.

## Intent

Xaj is the eighth playable hero and the last of the roster. His roles in the art are Steal and Burst, and his quote
is "Everything has a price. Even hope." (ART). He fights with two short knives, closer than anyone else, and his
special takes something from an enemy and spends it somewhere else: he steps into a swing, takes the blow out of it,
and lands it himself on his next hit, on that enemy or on another one.

## Decided (DEC-034, defaults)

- **He is a second Lantern Cities lead**, with Orion as his partner, as Valen and Lira are for the Dawnfaith and Elyra
  for the Foundry. In this spec he is playable with `--lead xaj` only, on Nimue's route. His opening, lines and place
  on a hero pick come in a later story spec.
- **His special is Snatch.** Two other options were weighed (below).
- **What he does is gameplay, not canon.** Nothing on screen says how he takes a blow: a trick, a device or magic.
  That he fights beside Orion, a machine, implies nothing about his trade with the machines (PROPOSED on his page)
  or about who was buying (WC-018, UNKNOWN).

## Two specs

1. **This one: the kit.** Moves, special, track, AI, drawing, tests. Playable with `--lead xaj`, not in the menus.
2. **Later: the story.** His opening, his lines, his epilogue, and his card on the Lantern Cities' pick.

## Goals, non-goals, anti-goals

**Goals**
- A player can tell within one fight that his question is "whose swing do I take, and where do I spend it?".
- He has to stand inside enemy reach to fight at all, and Snatch is the reason to be there.
- A missed Snatch costs enough to notice and little enough to try again in the same fight.
- The bot finishes every level of all four chapters as Xaj.
- All 64 Swift and 62 Godot reference runs replay unchanged.

**Non-goals:** menus, story lines, new levels, art beyond the code-drawn style.

**Anti-goals**
- Snatch plays like **the parry**. A parry answers a blow aimed at you and staggers the attacker. Snatch staggers
  nobody: the enemy keeps fighting, and Xaj is still in reach of its next swing.
- Snatch plays like **Caelen's Riposte**. Riposte spends the parry at once, on the same enemy. Snatch keeps the blow
  for up to 4 seconds and spends it on whoever he hits next.
- Snatch plays like **Orion's Adapt**. Adapt waits for a hit and turns it back at once. Snatch is a reach into a swing
  already under way, and nothing is turned back.
- Snatch plays like **Caelen's mark**, **Seraphine's heal**, **Nimue's decoy**, **Valen's hold**, **Elyra's rewire**
  or **Lira's recite**: it puts nothing on the target, restores nothing, draws no one, blocks nothing after, changes
  no side and asks for no time standing still.
- Any part of him that names a debt, a ledger, a toll, a payment or a price. His debts are UNKNOWN.
- A charge meter, a second health bar, or a new button.

## Approaches considered (special)

| Approach | Trade-off |
|---|---|
| **Snatch** (picked) | Steal and Burst in one press. Nearest to the parry, set apart by keeping the blow and by working on swings aimed at Orion |
| Take a Cut: for 3 s his hits return half their damage as health | Seraphine's heal by another road, and it makes the game easier |
| Strip: take an enemy's shield or ward for 5 s | Close to Break Guard and Slip Behind; only about five enemy kinds have a guard |

## Body and knives (starting values)

| | Xaj | For comparison |
|---|---|---|
| Health | 80 | the lowest: Nimue 85, Orion 90, Lira 90, Caelen 100, Valen 130 |
| Run speed | 290 | Nimue 300, Orion 285, Caelen 270 |
| Jump speed | 680 | Nimue 700, Caelen 660 |
| Size | 34 x 82 | Nimue 32 x 80, Orion 34 x 86 |
| Dodge | 14 frames at 600, safe on frames 1-9, cooldown 22 | Nimue 14 at 620, 1-10, 20 |
| Parry window | 6 | Caelen 8, the others 6 |

Two cuts (windup / active / recovery, damage, reach, lunge): **2/3/8, 8, 42, 40** and **3/3/12, 12, 48, 50**. The
shortest reach and lunge in the game (Orion: 50 and 56 reach, 120 and 150 lunge). A full chain does 20 damage in
about 22 frames, counted the way the Lira spec counts (Caelen 44 in 41, Elyra 24 in 33, Lira 31 in 42): fast, light,
and only at arm's length. The balance report measures it.

## Snatch

**Pressing it.** Special, off cooldown, on the ground. The press is resolved after everyone has moved, like Caelen's
mark (`wants_command`, `_resolve_commands`). Either way Xaj is locked in an **18-frame reach**: he cannot attack,
jump or dodge until it ends.

**What he can take.** The nearest enemy within **64 units in front of him** that is in its attack, before the end of
that attack's active frames, with a `strike` effect. Lobs, rains, eruptions, summons and other effects cannot be
taken. Whom the swing was aimed at does not matter: one aimed at Orion can be taken too.

**Taken.** That swing lands on nobody for the rest of it. The enemy is not staggered and its attack is not cut short:
it finishes the motion, and its next swing comes as usual. Xaj now **holds a stolen blow for 240 frames (4 s)**. The
cooldown is **480 frames (8 s)** from the press.

**Spending it.** His next hit that lands, on any enemy, adds **2 times the stolen swing's damage**, once. A held blow
never stacks: there is one or none, and before step 3 a press while he holds one does nothing and costs nothing. Enemy strikes do 3 to 22, so the bonus is 6 to 44. Ability swings spend it too.
It is lost if it runs out, or if the hit that would spend it is blocked from the front (a block spends it for
nothing).

**Missed.** With nothing to take in reach, the press still costs the 18-frame reach and a **150-frame (2.5 s)
cooldown**. So a mistake costs a moment in reach of the enemy, not the fight.

**The windows**, from `tuning.json` (an enemy's windup plus active frames): 12 to 23 frames on the small ones
(ratborn 13, zealot 12 to 19, solar guard's quick cut 12, scrap drone 22), 27 to 52 on brutes and soldiers, and 21
to 80 on bosses.

**Bosses.** Only their strikes can be taken. Nothing is interrupted. A boss still stops at each change of phase, so a
spent blow that crosses one is partly wasted, as for every hero. Against boss health (360 to 900) the largest bonus,
44, is 5 to 12 percent.

**Orion.** The held blow stays on Xaj through a switch to Orion and back; it is never handed to Orion.

## His track (defaults, DEC-034)

The shape every hero has: a new move, a special upgrade that changes behaviour, a signature move. No stat bumps.

| Step | Name | Card text | Trigger and effect |
|---|---|---|---|
| 1 | Closing Cut | A last cut ends your chain and bites deeper the weaker its target is. | Attack during the second cut's chain window: the `finisher` slot, 3/4/16, reach 50, 10 damage plus up to 14 more by the share of the target's health already gone (a new effect key, like `pull` and `throw`) |
| 2 | Snatch: Short Change | Snatch an enemy that is not swinging: its next blow lands empty. | With no swing in reach, Snatch marks the nearest enemy in reach instead: its next strike, started within 240 frames, lands on nobody. No stolen blow, and the full 480 cooldown |
| 3 | Double Cross | Special while you hold a stolen blow: snatch again and land both at once, or lose the first. | Ignores the cooldown once per held blow. A second take adds its blow at 1 times, so the bonus can reach 66. If the second press takes nothing, the first blow is lost too |

**What Short Change does to the risk.** At step 2 a press with no swing in reach is no longer a miss, so most of
Snatch's failure goes away. The cost moves elsewhere: no stolen blow, and the full cooldown. That is reported, not
tuned (DEC-030).

**How big Double Cross is.** At most 66 on top of his hit, about Lira's Last Word after Read On, and it needs two
swings in reach within 4 seconds. A boss still stops at each change of phase.

## AI

- **The bot playing Xaj** snatches when an enemy strike in reach has at least 6 frames before its active frames end.
  At step 2 it uses Short Change only on an enemy facing Orion or within 80 units. At step 3 it uses Double Cross only
  on a boss swing with 20 or more frames left. These are decided before any random draw, only when his special is
  Snatch.
- **Xaj as the AI partner** (when the player switches to Orion) uses the same rule, and never uses Double Cross. His
  bonus is scaled like any partner hit; the emptied swing protects the player in full.
- **An AI Orion** does not dodge or Adapt against an emptied swing; he keeps attacking.
- Nothing changes for a hero whose partner is not Xaj, so no existing run moves.

## How it looks

Code-drawn like the others: practical dark clothing built for close fighting, two short knives (all from the art).
Taking a swing: a quick hooked reach toward the enemy's weapon, and a small spark that stays at his off hand while he
holds the blow, fading as the 4 seconds run out. Spending it: the spark leaves with the cut. An emptied enemy swing
shows its motion without its trail. It must not look like Nimue's decoy or lantern flare. The creator judges the
pixels.

On the HUD the special reads SNATCH.

## Reaching him before the story exists

- `--lead xaj` plays Nimue's route through `PREVIEW_LEADS` in `game/game_scene.gd` (`{"xaj": "nimue"}`). No scenes
  play for him and nothing is saved. The preview claims no shared history with Nimue (UNKNOWN).
- He is not in `index.json`'s `route` or `factions`, and not on any hero pick, until his story spec.

## Constraints

- The simulation stays deterministic: the bans in `tools/check_sim.sh` hold. New fighter fields (the held blow, its
  frames, an emptied swing, Short Change's mark) enter the state hash only when set, are explicit branches rather
  than factors of 1.0, and add no random draw.
- His entry in `data/tuning.json` is port-only. The Swift entries do not change. `sim/tuning.gd` is generated by
  `tools/gen_tuning.py`.
- The hard-coded hero lists need him, as they did for Elyra and Lira: the name colour in `game/dialogue_view.gd`, the
  special's name in `GameScene.special_name`, and the rest found by the same search.
- Every bot and Orion change is gated to Xaj. Both replay sets run before each commit that touches the sim or a bot.

## How we know it works

- A test per rule of Snatch: on the ground, in the air (nothing), nothing in reach (the 18-frame reach and the
  150 cooldown), a swing taken (lands on nobody, no stagger, the motion finishes, the 480 cooldown), a swing aimed at
  Orion taken, a non-strike effect refused, a swing past its active frames refused; the held blow spent on the same
  enemy and on another, spent by an ability swing, lost when it runs out, lost on a front block, never stacked; a
  switch to Orion and back keeping it.
- A test for each ability with and without its step.
- The bot finishes every level as Xaj at the chapter's step. New reference runs are recorded for him, in their own
  commit; none of the existing 126 moves.
- The balance report gets his rows, with snatches attempted, taken, missed, expired and blocked per fight, beside
  Nimue's rows. If the bot takes almost none on small enemies, or nearly every boss swing, the report says so: both
  are failures of the idea. Per DEC-030 ("Harder = better") a hard fight is not a reason to ease him.
- The creator plays him.

## As built (2026-12-17)

No approved number changed. What was left open, or found while building:

- **The end of a swing's active frames:** Snatch takes a strike while its frame is before windup plus active.
- **Closing Cut** adds 14 times the share of health the target has lost: nothing on a fresh enemy, 14 on one about to
  fall, in a straight line between.
- **The held blow** lasts 240 frames counted from the frame after the press, and is lost with a `stolenLost` event.
- **A Double Cross that finds no swing** loses the first blow too, and Snatch cools down for at least its miss time
  (150 frames).
- **A Double Cross that takes a swing** starts a fresh 240-frame hold for both blows, so one pressed in the first
  blow's last frames does not run out during its own reach. Confirmed by the creator (DEC-036).
- **"Blocked from the front"** is a guard facing his cut, on a target that is open and not warded. Armour that is not
  open, or a ward (the Cinder King while his Ratborn shield him), blocks the cut but keeps the held blow, even if the
  target is also guarding. Confirmed by the creator (DEC-036).
- **A fallen Xaj's blow** goes without a word: no LOST over him while Orion fights on.
- **Short Change** marks the enemy for 240 frames; its next strike lands on nobody. A thrown shot (a lob) does not use
  the mark.
- **An AI Orion** ignores an emptied swing everywhere he reads threats: no dodge, no Adapt, no Interpose.
- **The bot spends a held blow at once**, by attacking whatever is in reach, so it never holds one long enough to
  Double Cross; only the tests and the player use it. At steps 2 and 3 the bot's Short Change rule spends the cooldown
  whenever no swing is in reach, so it takes far fewer boss swings there (`docs/balance/2026-12-17-xaj.md`). Both are
  left for the creator.
- **How he looks:** a violet rim (the Lantern Cities' light, as Nimue's), dark close-cut clothes with a wrap at the
  neck, a short knife forward and one held reversed in the off hand. The reach is that hand thrown out with a white
  crook; the held blow is a small white spark at it, fading over the 240 frames, a little larger after a Double
  Cross, and leaving as a white streak with the cut that spends it.

## Left to the builder

Sounds (from the existing set), pose timing, the bot's exact thresholds, how Closing Cut scales between its ends,
exactly which frame of a swing counts as the end of its active frames, and how the spark is drawn.
