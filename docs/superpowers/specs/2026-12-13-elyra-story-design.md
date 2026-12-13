# Elyra's story: design (DRAFT-019)

Status: **APPROVED (DEC-029, 2026-12-13).** The creator's words: "Sent for him (Recommended)" for her opening, "Stays at
the Heart (Recommended)" for her epilogue, "Approve as written" for her lines, card and order of scenes, "She repaired
it" for the `protocol.end` line (the safer variant was not picked), and "Approve all six" for the other world claims
(WC-034 to WC-037).

## Intent

DEC-027 made Elyra a second Foundry lead beside Caelen, with Orion as her partner, and her kit is built (DEC-028,
PR #8). DEC-028 left "why she walks with Orion, her opening, her lines and her epilogue" UNKNOWN. This spec gives
her what every other lead has, so she can go on the New Game screen:

1. an opening that ends on the same `orion: trusted` / `watched` choice as the others;
2. one line in each of the 21 shared scenes that branch per lead (Chapters 1 to 4; checked against the data: 21 plus
   `engine.epilogue`);
3. a personal epilogue;
4. her card on the hero pick that already exists (DEC-026: a faction with more than one lead gets a second screen;
   the Foundry now has two).

The draft follows the cast sheet (PROPOSED, `Characters/Elyra.md`):

> Caelen's colleague, still inside the Foundry's chain of command. She believes the AI can be corrected rather than
> destroyed, which sets her against Caelen and, at first, against Orion.

Her personal question (PROPOSED): *How long can practical optimism last when every alternative has a cost?*

## Goals, non-goals, anti-goals

- **Goal:** a player who finishes as Elyra sees her trust move. In Chapter 1 she trusts the system she maintains and
  treats Orion as a fault to fix. By Chapter 4 she has seen what that system was part of, and she still refuses the
  choice between breaking a thing and obeying it.
- **Goal:** her voice is distinct. Caelen is uneasy and searching; Seraphine wry and warm; Nimue street-sharp; Valen
  blunt and protective. Elyra is practical and quick, speaks in faults, fixes, orders and inspections, and keeps
  looking for the other option. She is never cynical.
- **Non-goal:** new levels beyond her opening, new enemies, new mechanics, changes to the other leads' lines.
- **Anti-goals:**
  - settling anything UNKNOWN by accident: her rank, her relationship to the Foundry's leadership, whether she
    inherits Halvard's tie to Foundry order, whether the AI *can* be corrected (the AI's mandate stays UNKNOWN);
  - linking her to Caelen on screen. They never meet in her route, and his past on the line is his story;
  - making the Foundry's people the AI. Her colleagues stay people; the order she carries has no named author;
  - her optimism being proved right. Nothing on screen tells her she was right to want it fixed.

## Decision 1 (made): her opening, "Sent for him"

A new small level, **The Repair Bay**, inside the Foundry, about the size of the Sun Gauges. She is on duty,
carrying an order to bring the defector unit in for correction, not for scrap. She finds Orion. He cannot lie, and
tells her nothing went wrong in him: he stopped obeying. She decides to see for herself on the way out. The cast
sheet's "Orion as an obstacle" is her first scene. The level should teach Rewire: there are machines on the repair
floor, and her special is hers from the start.

Scene `repair.arrive` (start of level):

1. ELYRA: Defector unit, last logged in the repair bay. Bring it in for correction.
2. ELYRA: Correction, not scrap. Whatever broke in it, I can fix.

Scene `repair.orion` (where the others meet Orion):

1. ORION: You carry an order. Is it for me?
2. ELYRA: It is. Correction. Whatever went wrong in you, I can find it.
3. ORION: Nothing went wrong. I stopped obeying. The way out runs past the Protocol, and I cannot open the last door
   alone.
4. ELYRA: Then show me. If you're broken, I'll see it on the way.
5. Choice:
   - "Walk beside me. Show me." → `orion: trusted`
     - ORION: Beside. Then you should know I cannot lie, not even to be kind.
     - ELYRA: Good. That makes you the easiest unit I've ever inspected.
   - "Walk ahead, where I can check on you." → `orion: watched`
     - ORION: Ahead. Check as often as you like. You will find the same thing each time.

New Game card (Foundry, Elyra):

| Field | Text |
|---|---|
| Title | The Engineer *(ART)* |
| Quote | "There's always another way." *(ART)* |
| Motive | Bring the defector unit in for correction. Not for scrap. |

The motive line is what she believes at the start, not what happens.

## The 21 shared scenes

⚑ marks a line that rests on a world claim below.

### Chapter 1

| Scene | Line |
|---|---|
| `hall.enter` | ELYRA: The Machine Hall. I've signed off on half these units. Every one passed inspection. ⚑3 |
| `locks.arrive` | ELYRA: I keep these locks oiled. I never asked what they were keeping in. ⚑3 |
| `warden.wake` | ELYRA: It's following its last order. That isn't a fault. That's the design. |
| `protocol.end` | ELYRA: I signed off on its repairs for years. I never once read the rules it judged by. ⚑6 |

### Chapter 2

| Scene | Line |
|---|---|
| `market.arrive` | ELYRA: Foundry parts on market stalls, and every one still carries its stock mark. ⚑4 |
| `market.ratborn` | ELYRA: Ratborn. Hungry, that's all. Knock them down and let them run. |
| `canal.arrive` | ELYRA: A toll on the water. Someone built a system and forgot who it was for. |
| `roofs.arrive` | ORION: Night Weavers keep these roofs. If you see two of one, one of them is not there. · then ELYRA: Then I test both. |
| `docks.arrive` | ELYRA: Shipping crates under Foundry seals. I've signed manifests like these. ⚑3 |
| `vault.wake` | CINDER KING: A Foundry engineer. Come to fix my scales? ⚑7 · ELYRA: I came to see whose goods they weigh. · then the shared "price" line |
| `vault.end` | ELYRA: Our seal, page after page. I balanced books like these and never asked where the goods went. |
| `lamp.wake` | ELYRA: He's putting out the lamps one by one. Someone should ask him why before we stop him. |

### Chapter 3

| Scene | Line |
|---|---|
| `road.arrive` | ELYRA: Dawnfaith land. They'll see the Foundry's armour before they see me. |
| `bells.arrive` | ELYRA: Silent bells. A broken linkage, probably. Probably. |
| `cloister.arrive` | ELYRA: Every wall lit by hand. It still runs as tight as anything we build. |
| `sworn.wake` | ELYRA: Two of them, moving as one. Whoever trained them left no room for a second opinion. |
| `stair.arrive` | ELYRA: No lift, no rail. They want you to earn the top. |
| `oracle.wake` | ELYRA: You saw us coming. Then you know I didn't come to break anything. |
| `oracle.end` | ELYRA: She was sure there was only one way. I've never once found only one way. |

### Chapter 4

| Scene | Line |
|---|---|
| `approach.arrive` | ELYRA: Half-built, and still building. I never saw a work order for any of this. |
| `heart.end` | ELYRA: Whatever you were built for, I don't believe it had to be this. ⚑5 |

## Decision 2 (made): her epilogue, "Stays at the Heart" (ALTERNATE, like the others)

She stays by the halted Engine to understand it before anyone breaks it or starts it again. Her line, then Orion's
answer for `trusted`, then for `watched`:

- ELYRA: Everyone wants it broken, or running again. I'm staying until someone understands it first.
- ORION (trusted): Then I will stay too. I know what it is to be a machine someone wants to fix.
- ORION (watched): Stay, then. Watch it the way you watched me.

Orion's trusted line closes her opening (she came to fix him). His watched line is a plain fact about the route.

## World claims to approve

1. **The Repair Bay:** a floor of the Foundry where its machines are mended (`repair.arrive`).
2. **An order went out to bring Orion in "for correction".** It names no author: the Foundry's people, the Protocol
   or the AI could each have issued it, and that stays UNKNOWN. "Correction" as a Foundry practice for machines is
   new.
3. **Elyra's work:** she inspects and maintains the Foundry's machines and works, and signs its paperwork (`hall.enter`,
   `locks.arrive`, `docks.arrive`, `vault.end`). This answers part of "her professional history"
   (UNKNOWN on her page) and nothing about her rank or who she answers to.
4. **Foundry parts reach the Ember Market still carrying stock marks** (local colour; agrees with Caelen's "Foundry
   crates, on market stalls").
5. **Elyra believes the AI did not have to be what it became** (`heart.end`). Her belief only. The line does not say
   what it was built for, and whether it can be corrected stays UNKNOWN.
6. **She repaired the Protocol for years** (`protocol.end`). Its hardware, not its rules: the people who maintain a
   machine are still not the AI. Safer variant, if Foundry staff should stay away from the Protocol: "It judged by
   rules I never once read."
7. **The Cinder King knows a Foundry engineer on sight** (`vault.wake`; the same kind of claim as Valen's armour,
   WC-031 to WC-033).

Claims already approved and reused: Orion cannot lie (DEC-012), and claims only what he knows, so he asks rather
than tells in `repair.orion` (WC-014); the Foundry's seal is in the Cinder King's ledgers (Caelen's shipped `vault.end`
line); the Heart is halted and the AI speaks (DEC-019, DEC-020); "the way out runs past the Protocol" and "the
last door" (SH-002).

## Guards kept

- No line names Caelen, her rank, her superiors, or Halvard.
- No line says what the AI was built for, or that it can or cannot be corrected. `heart.end` and the epilogue are her
  belief and her intention.
- `approach.arrive` is what she saw, not a claim that nobody in the Foundry authorised the Engine.
- The order in `repair.arrive` has no author.
- Her trust in the system costs her on screen: `protocol.end` and `vault.end` are admissions, and nobody comforts her.
- Her quote ("There's always another way") is echoed once, in `oracle.end`, not spoken outright.

## What's left to the builder (after approval)

- `data/story/chapter1-4.json`: an `elyra` branch with `requires: {"lead": "elyra"}` in each of the 21 scenes and the
  epilogue, chained before the fallback. Same trap as Valen's: in `approach.arrive`, `heart.end` and
  `engine.epilogue` Nimue's line has no `requires`, so splice Elyra's in before it. Scan every scene for
  `requires.lead`.
- `data/story/chapter1.json`: the scenes `repair.arrive` and `repair.orion`.
- `data/levels/repair_bay.json`: the opening level, sized like the Sun Gauges, with machines to turn so it teaches
  Rewire, and a test that the bot finishes it.
- `data/index.json`: Elyra's route (`opening: repair_bay`, then the shared Foundry levels). Remove `elyra` from
  `GameScene.PREVIEW_LEADS`, so she stops borrowing Caelen's route and her scenes play.
- New Game: her card on the Foundry's hero pick.
- Tests: the new level and route finish (bot), every scene resolves to an Elyra line for `lead: elyra` and to the
  unchanged line for every other lead, and the old Swift and Godot replays stay unchanged (her own reference runs
  move: re-record them in their own commit).
- The bible, after approval: DECISION_LOG entry, `CANON.md`, `Characters/Elyra.md`, `Characters/Orion.md`,
  `Games/TheLastLight2D.md` (openings table, epilogues), `Locations` (the Repair Bay).
