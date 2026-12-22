# Finishing the game before art and sound

Date: 2026-12-22. Status: approved by delegation. The creator's words: "assume all your recomendations about game,
characters, levels. Just finish the whole game without asking me any more questions. Go with your recommendations.
Make the game entertaining. When you finish, we will take care of art and sound".

## Why

The story runs to the last boss, but a playthrough is thin between bosses: 4 to 13 enemies a level, met one or two at a
time, no set pieces, and nothing to come back for. Two approved Chapter 4 enemies were never built.

## Constraints

- Chapters 1-3 are replayed bit-exact against Swift. Their level files, shared tuning and shared sim paths stay as they
  are. No existing golden, Swift or Godot, is re-recorded.
- Approved kits, names, cards, boss numbers and difficulty stay ("Harder = better").
- No UNKNOWN in the bible is answered. New names are WORKING.
- No art, no sound, no credits spent. Placeholder figures only, machines lit red.
- Merging and TestFlight stay the creator's.

## Approaches

1. Edit the level files. Breaks the Swift oracle. Rejected.
2. Port-only levels only (Chapter 4 and the openings). Leaves three chapters thin. Rejected.
3. **A play layer (chosen).** `data/play/<level>.json` is laid over the level when a person plays. The replay suite
   loads the bare level, so the oracle still proves the engine; new tests and new goldens prove the layer.

## What gets built, and how each is proven

| # | Item | Proof |
|---|---|---|
| 1 | **Play layer**: `Level.load_play(id)`; keys `ambushes`, `enemies` (replaces), `scenes` (replaces), `joins` (one more kind comes with what a boss calls) | Bare levels load unchanged; 64 Swift and 72 Godot goldens still match |
| 2 | **Ambushes**: the way shuts on both sides, two or three waves come in, clearing them opens it, heals, and raises a fallen partner. At least one in every level that is not a boss room, two in the longer ones | `test_play.gd`; every lead finishes every level with the layer on; balance report with real health |
| 3 | **Stand-in**: keeps its routine and ignores the heroes until one of them is struck, then all nearby turn. It waits for a missed swing and answers it | `test_play.gd` |
| 4 | **Scaffold Crawler**: clings above the path, drops when a hero passes under, then bites close and throws parts from range. The Mason's drones are joined by one Crawler | `test_play.gd` |
| 5 | **A won boss fight stays won**: when the boss falls, what it called falls too | `test_play.gd` |
| 6 | **Records**: best time, shards found and "unbroken" (nobody downed) per level and lead, on the results and in Chapters | `test_flow.gd` |
| 7 | **Last Stand**: endless waves from every region with a boss every fifth, best wave kept per lead, in Chapters | `test_play.gd`, `test_flow.gd` |
| 8 | **Story**: a Foundry Yard scene (the only level without one); the Still Quarter's scene moves to mid-level beside the Stand-ins; the text issues found after build 8 | `test_story.gd`, Fable canon review |
| 9 | **Leftovers**: the leak at exit, the Windows menu font | Clean exit; font check |

## Not doing

The Heart's "last beat" and unmade floor (the finale is already thin for Nimue), new heroes, new chapters, retunes, a
shop, currency or grinding, art, sound, Android, Steam.

## Finish line

All nine rows proven, the full suite and CI green, a fresh review of the branch with its real findings fixed, desktop
snapshots looked at, bible, backlog and memory updated, PR open and unmerged.

## Ledger

Status 2026-12-22: rows 1 to 9 are built. Rulings:

- Ruling: Machine Hall's rooms got smaller and Chapters 2 to 4 fuller. The third level was the hardest in the game.
- Ruling: the Still Quarter stays the quietest level.
- Ruling: no ambush may hold a gate (a room in the Still Quarter could split the heroes for good).
- Ruling: heroes the computer drives leave idle Stand-ins alone, as Orion says to.
- Ruling: Stand-in patience 110 to 60; long-reach lunge 220 to 90; Crawler bite lunge 240 to 60 (their blows went past the target).
- Ruling: a Crawler joins the Mason's drones instead of replacing them. Replacing them left every hero healthier than the
  approved fight did. This changes a fight the creator had chosen not to retune: over ten seeds every hero still wins all
  ten; the lowest health at the end is the same for five, falls from 55 to 25 for Nimue and rises from 66 to 76 for Valen.
  To undo it, empty `JOINS` in `tools/gen_play.py` and run that script.
- Ruling: Crawler bite damage 12 to 14.
- Ruling: menus use the bundled Figtree off Apple systems.
- Ruling: after a fall, a room already cleared stays cleared, also when the checkpoint stands inside it.
- Ruling: the Last Stand keeps the best wave as each one starts, so leaving on your feet counts.
- Ruling: Elyra can Rewire Stand-ins and Scaffold Crawlers; both are machines.

Review of the whole branch (Fable, 2026-12-22): six findings, all reproduced and fixed. Nimue could Switchback out of a shut
ambush and be locked out for good; a fall in the Toll Canal could skip its ambush; leaving the Last Stand lost the wave;
the results could say "0 DOWNED"; an odd records file broke Chapters; Orion could wake Stand-ins by swinging at a soldier
placed too near them. Set aside: the M debug key in the Last Stand jumps to level 1 and saves it, as it already did from the
Training Room.

After build 0.2 (9):

- Ruling: while a room is shut, enemies left outside wait, and no blow crosses the wall. They used to go on fighting through
  it (the review saw this as gunners only; soldiers and brutes also struck through the wall), and nobody inside could reach them.
- Fixed: on an iPhone SE the boss bar covered the end of the health bar. The help line covered the level's name there, and
  on larger iPhones on levels with long names.

- Known: the test bot loses the Foundry Yard as Nimue and Xaj by missing a jump over a pit, with or without the layer.
- Known: `Autopilot` stands still without a level; measure the Last Stand with `DemoBot`.
