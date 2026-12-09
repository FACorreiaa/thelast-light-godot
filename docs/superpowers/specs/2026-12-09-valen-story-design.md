# Valen's story: design (DRAFT-017)

Status: **APPROVED (DEC-026, 2026-12-09).** Creator: "Go with your recommendations". Taken: decision 1 A (The Breach),
decision 2 A (hero pick after the faction pick), decision 3 A (he keeps hunting, but asks first); the five claims
accepted (WC-031 to WC-033) and the lines approved as drafted, the Sworn line in its main form.

## Intent

DEC-024 made Valen a second Dawnfaith lead, with Orion as his partner through all four chapters, and left his story
for a later spec: "why a machine-hunter starts out beside Orion, his opening, his lines and his epilogue" are UNKNOWN.
His kit is built (PR #6). This spec gives him what every other lead has, so he can go on the New Game screen:

1. an opening that ends on the same `orion: trusted` / `watched` choice as the other three;
2. one line in each of the 22 shared scenes that branch per lead (Chapters 1 to 4);
3. a personal epilogue;
4. a way to choose him at New Game.

The creator said "start" (2026-12-09) when offered a draft built on the cast-sheet arc, so this draft follows it:

> A machine-hunter all his life, gentle with everyone else. Fighting beside a machine that protects people breaks
> something in him. *(cast sheet, PROPOSED)*

His personal question (PROPOSED, `Characters/Valen.md`): *When does keeping an oath betray the people it was meant to
protect?*

## Goals, non-goals, anti-goals

- **Goal:** a player who finishes as Valen sees him change. In Chapter 1 he hates Orion and says so. By Chapter 4 he
  is putting himself between Orion and harm. His hatred of machines is real, shown, and costs him something.
- **Goal:** his voice is distinct. Seraphine is wry, warm and short. Caelen is uneasy and searching. Nimue is street-sharp.
  Valen is blunt, protective and slow to soften. He talks about standing, holding and guarding; he is gentle with people
  and hard on machines.
- **Non-goal:** new levels beyond his opening, new enemies, new mechanics, changes to the shared scenes' other branches.
- **Anti-goals:**
  - settling anything UNKNOWN by accident: his oath's content, who commands him, how the Dawnfaith is organised
    (open question 6), his bond with Seraphine, whether he knew the Sworn or the Last Oracle;
  - making the Dawnfaith right or wrong by having its paladin be heroic;
  - turning him into a second Seraphine. He does not carry records or talk about the light's measurement.

## Decision 1: his opening (place, motive, how he meets Orion)

All three options end on the `orion: trusted` / `watched` choice, so The Protocol's lines work for him.

| | Opening | Motive | How he meets Orion | Consequence |
|---|---|---|---|---|
| **A (recommended)** | **The Breach**: a new opening level through a gap in the Foundry's outer wall | He hunts the Foundry's machines; tonight he goes in after them | A machine swings at his back; Orion takes the blow | The arc starts in the first minute: a machine protects him, which he says machines never do. Both choices are believable: "trusted" as grudging thanks, "watched" as a blade still drawn. Costs one new level, the size of the Sun Gauges. |
| B | The Sun Gauges, Seraphine's level, with his own lines | Same | Same, told in lines only | No new level. Both Dawnfaith leads open in the same place, and the Sun Gauges are about measuring the light, which is Seraphine's thread, not his. |
| C | He follows Seraphine in | To protect her | Orion finds him | Settles his bond with Seraphine (UNKNOWN). Not recommended. |

### Lines for option A

Scene `breach.arrive` (start of level):

1. VALEN: Every machine I've broken walked out of this place.
2. VALEN: Tonight I go in after the rest.

Scene `breach.orion` (where the others meet Orion; the blow is told, not staged):

1. ORION: Are you hurt? It was aiming for your back.
2. VALEN: You stood in front of its blow. Machines don't do that.
3. ORION: I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.
4. Choice:
   - "Walk beside me. For now." → `orion: trusted`
     - ORION: Beside. Then you should know I cannot lie, not even to be kind.
     - VALEN: Good. Don't start.
   - "Walk ahead. My blade stays drawn." → `orion: watched`
     - ORION: Drawn, then. In your place, I would not lower it either.

New Game card (Dawnfaith, Valen):

| Field | Text |
|---|---|
| Title | The Paladin *(ART)* |
| Quote | "As long as one light still burns, we fight." *(ART)* |
| Motive | Go in through the breach. Break the machines where they're made. |

The motive line is deliberately what Valen believes at the start, not what happens.

## Decision 2: how the player picks him at New Game

The faction screen has one card per faction, and the Dawnfaith card starts Seraphine.

| | How | Consequence |
|---|---|---|
| **A (recommended)** | Pick a faction, then, when it has more than one lead, pick the hero on a second screen of lead cards | Scales to Elyra, Lira and Xaj later (seven leads, three factions). One extra tap for Dawnfaith players. |
| B | A fourth card on the faction screen, "The Dawnfaith: Valen" | No new screen. Four cards are cramped in iPhone landscape, and seven will not fit. |

## The 22 shared scenes

One Valen line per scene, or the pair shown. Orion's answers that depend on `trusted` / `watched` are already in each
scene and stay unchanged. Lines marked ⚑ carry a world claim (next section).

### Chapter 1

| Scene | Line |
|---|---|
| `hall.enter` | VALEN: I've broken them one at a time on the roads. Here they stand in rows. ⚑2 |
| `locks.arrive` | VALEN: Every door here waits to be told to open. Like everything the Foundry made. |
| `warden.wake` | VALEN: A guard that only faces forward. I know how to stand like that. |
| `protocol.end` | VALEN: It gave the orders, and the machines obeyed. I know what that looks like now. |

### Chapter 2

| Scene | Line |
|---|---|
| `market.arrive` | VALEN: Lamps on every stall, and children selling them. ⚑3 · then ORION: You watch the children. I will watch the crowd. |
| `market.ratborn` | VALEN: Ratborn. Hungry, not wicked. I'll strike to stop them, nothing more. |
| `canal.arrive` | VALEN: A price on every gate. Light, water, passage. Is anything here free? |
| `roofs.arrive` | ORION: Night Weavers keep these roofs. If you see two of one, one of them is not there. · then VALEN: Then I strike the one that's real. |
| `docks.arrive` | VALEN: Foundry crates. Whoever buys from the machines is no better than they are. |
| `vault.wake` | CINDER KING: A Dawnfaith blade, walking with a Foundry machine. Now I've seen everything for sale. ⚑4 · VALEN: Not everything. · then the shared "price" line |
| `vault.end` | VALEN: Our seal, in the same book as the Foundry's. I don't know what to do with that. |
| `lamp.wake` | VALEN: One man putting out the lights while people watch from their doors. Not while I stand here. |

### Chapter 3 (Dawnfaith land: the guards matter most here)

| Scene | Line |
|---|---|
| `road.arrive` | VALEN: Dawnfaith land, and a Foundry machine at my side. Stay behind me, Orion. |
| `bells.arrive` | VALEN: The hour bells. I've never heard them silent. |
| `cloister.arrive` | VALEN: They light every wall in here, and leave the road outside dark. |
| `sworn.wake` | VALEN: They'll keep that oath to their last breath. Someone should ask who it still protects. |
| `stair.arrive` | VALEN: A long climb, and no cover. Stay behind me. |
| `oracle.wake` | VALEN: You watched every step we took. Then you saw what walks beside me. |
| `oracle.end` | VALEN: She called it gentle. Nothing that makes everyone still is gentle. |

### Chapter 4

| Scene | Line |
|---|---|
| `approach.arrive` | VALEN: Machines building over a drowned city. Everything I ever hunted, in one place. |
| `heart.end` | VALEN: I've broken machines all my life. The one beside me learned to stand in front of people. Yours never did. ⚑2 ⚑5 |

## Decision 3: his epilogue (ALTERNATE, like the other three)

Claim 10 of DEC-019 approved the epilogue directions for three leads only, so his direction needs its own verdict.
Each option is his line, then Orion's answer for `trusted`, then for `watched`.

**A (recommended): he keeps hunting, but asks first.** His trade changes, not his home. Different from Seraphine's
homecoming.

- VALEN: There are still machines on the roads. From now on I ask what they're guarding before I break them.
- ORION (trusted): Ask me first. I know most of them.
- ORION (watched): Ask, then strike. That is already more than you gave me.

**B: he goes home and answers for Orion.** Closest to the cast-sheet line about obedience. Close to Seraphine's
epilogue in shape.

- VALEN: They'll ask why I came home with a machine at my back instead of in pieces. I'll tell them it held the line.
- ORION (trusted): Then I will stand where they can see me, and hold it again.
- ORION (watched): Bring me before them. You have watched me long enough to say what I did.

**C: he stays at the Engine to guard the drowned city.** Settles nothing about the Dawnfaith, but claims there are
people left there to guard, which is new. Not recommended.

## World claims to approve

1. **The Breach:** there is a gap in the Foundry's outer wall that someone can walk through (option A only).
2. **Valen has hunted the Foundry's machines all his life,** on the roads outside the Foundry (cast sheet, PROPOSED;
   `breach.arrive`, `hall.enter`, `heart.end`). This means Foundry machines come out beyond its walls.
3. **Children sell lamps in the Ember Market** (local colour, `market.arrive`).
4. **The Cinder King knows Dawnfaith armour on sight** (`vault.wake`; his look is ART).
5. **Orion "learned" to stand in front of people** (`heart.end`). This says Orion changed, not who built him or why.

Claims already approved and reused: Orion cannot lie (WC-012 to WC-015, DEC-012); the Dawnfaith seal is in the Cinder
King's ledgers (DEC-013); the AI speaks through its machines (DEC-020); Valen can call on the Light (WC-030; not used
in any line).

## Guards kept

- No line names his oath, who he serves, or who gives him orders. `sworn.wake` asks who an oath protects; it does not
  say he has sworn one. Safer variant if even that reads as his oath: "They'll keep it to their last breath. I hope
  it's still worth that."
- No line says how the Dawnfaith is organised (open question 6). "Our seal" (`vault.end`) reuses DEC-013.
- Nothing links him to Seraphine, the Sworn or the Last Oracle. `oracle.wake` is about Orion, not her.
- Nothing about what the Light is, or how he learned to call on it (WC-030 keeps those UNKNOWN).
- His hatred has a cost on screen: `docks.arrive` is unfair to the Lantern Cities, and nobody tells him he is right.

## What's left to the builder (after approval)

- `data/story/chapter1-4.json`: a `valen` branch with `requires: {"lead": "valen"}` in each of the 22 scenes, chained
  before the fallback. **Trap:** in `approach.arrive`, `heart.end` and `engine.epilogue`, Nimue's line has no
  `requires`, so any new lead falls through to her lines. Builder's call: splice Valen's line between Seraphine's and
  Nimue's (Seraphine's `otherwise` points to his), so Nimue's fallback is never reached for him and nothing else moves. Also scan every scene for `requires.lead`, not only those that mention Nimue.
- `data/story/chapter1.json`: the scenes `breach.arrive` and `breach.orion`.
- `data/levels/breach.json`: the opening level (option A), sized like the Sun Gauges. It should teach Hold the Line:
  his special is unlocked from the start.
- `data/index.json`: Valen's route (`opening: breach`, then the shared levels). Remove `valen` from
  `GameScene.PREVIEW_LEADS`, so he stops borrowing Seraphine's route and his scenes play.
- New Game: the lead screen (decision 2) and Valen's card.
- Tests: the level checks for the new level and route (bot finishes it), every scene resolves to a Valen line for
  `lead: valen` and to the unchanged line for every other lead, and the old Swift and Godot replays do not move.
- The bible, after approval: DECISION_LOG entry, `CANON.md`, `Characters/Valen.md`, `Characters/Orion.md`,
  `Games/TheLastLight2D.md`, `Locations` (the Breach).
- Today (PR #6), `--lead valen` plays Seraphine's levels and no scenes, so he never speaks Nimue's lines.
