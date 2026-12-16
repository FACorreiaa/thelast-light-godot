# Lira's story: design (DRAFT-021)

Status: **APPROVED (DEC-033, 2026-12-16).** The creator's words: "The Record Hall (Recommended)" for her opening,
"Writes it all down (Recommended)" for her epilogue, "Approve as written" for her lines, card, opening and epilogue,
and "Approve all seven" for the world claims (WC-038 to WC-042).

## Intent

DEC-031 made Lira a third Dawnfaith lead beside Seraphine and Valen, with Orion as her partner, and her kit is built
(DEC-032, PR #11). Her opening, her lines, her epilogue, and why she walks with Orion are still UNKNOWN. This spec
gives her what every other lead has, so she can go on the New Game screen:

1. an opening that ends on the same `orion: trusted` / `watched` choice as the others;
2. one line in each of the 21 shared scenes that branch per lead;
3. a personal epilogue;
4. her card on the Dawnfaith's hero pick, which grows from two cards to three.

The draft follows the cast sheet (PROPOSED, `Characters/Lira.md`) and `COLLAPSE_MYSTERY.md`:

> She prayed for the sun and watched it keep dying, then went to the archives instead.
>
> Scholars such as Lira hold that the supernatural is real but priestly explanations still need scrutiny.

Her quote (ART): "Faith without understanding is just fear." Her question (PROPOSED): *Can learning preserve faith
instead of destroying it?*

## Goals, non-goals, anti-goals

- **Goal:** a player who finishes as Lira sees her keep both her faith and her questions. She reads the Foundry's
  records, the Cinder King's ledgers and the Oracle's certainty, and never once mocks the faith. In the end she
  writes down what she saw, so people can read it before they pray over it.
- **Goal:** her voice is distinct from the other five leads:
  - Caelen is uneasy and searching.
  - Seraphine is wry and warm.
  - Nimue is street-sharp.
  - Valen is blunt and protective.
  - Elyra is practical, and talks in faults and fixes.
  - **Lira** is curious and exact. She talks in records, pages and questions, and says the true thing before the
    kind one.
- **Goal:** her opening differs from Seraphine's. Seraphine goes in to check the Foundry's *measurements* of the light
  against her faith's records. Lira goes in to read *everything else* the Foundry wrote down: its orders, its
  repairs, what it builds and why.
- **Non-goal:** new levels beyond her opening, new enemies, new mechanics, changes to the other leads' lines.
- **Anti-goals:**
  - Settling anything UNKNOWN by accident:
    - her standing in the faith (no "novice", no rank, no order of her own);
    - her magical specialities;
    - what she has already found;
    - Seraphine's secret;
    - the AI's mandate.
  - The faith shown punishing her truth. How her record is received stays open.
  - Her learning shown as proof that the faith is wrong. She questions explanations, not the Light.
  - Linking her to Seraphine or Valen on screen. They never meet in her route.

## Decision 1 (made): her opening, "The Record Hall"

A new small level, **The Record Hall**, inside the Foundry, about the size of the Sun Gauges. Shelves of the
Foundry's written records. She has come to read what the Foundry wrote down before anyone prays over the dark. Orion
finds her among the shelves. The level should teach Recite: enemies wake far enough away that she has time to read
before they reach her, and her special is hers from the start.

Scene `records.arrive` (start of level):

1. LIRA: The Foundry writes everything down. Orders, repairs, what it builds and why.
2. LIRA: If there's an answer to the dark, someone here wrote it on a page. I mean to read it.

Scene `records.orion` (where the others meet Orion):

1. ORION: You are reading the Foundry's records. Few people come here to read.
2. LIRA: Then they're missing the best part of the building. And you? You don't move like the others.
3. ORION: I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.
4. LIRA: A machine that chose. That isn't in any book I've read. ⚑3
5. Choice:
   - "Walk beside me. I have questions." → `orion: trusted`
     - ORION: Beside. Then you should know I cannot lie, not even to be kind.
     - LIRA: Good. Then I'll ask the hard ones first.
   - "Walk ahead, where I can study you." → `orion: watched`
     - ORION: Ahead. Study me as long as you like. I am not sure what you will find.

New Game card (Dawnfaith, Lira):

| Field | Text |
|---|---|
| Title | The Scholar *(ART)* |
| Quote | "Faith without understanding is just fear." *(ART)* |
| Motive | Read what the Foundry wrote down. Understand the dark before praying over it. |

The motive line is what she sets out to do, not what she finds.

## The 21 shared scenes

⚑ marks a line that rests on a world claim below.

### Chapter 1

| Scene | Line |
|---|---|
| `hall.enter` | LIRA: Every unit here has a number. Somewhere there's a book that says what each one is for. |
| `locks.arrive` | LIRA: A lock is only a question with levers. Read it in order. |
| `warden.wake` | LIRA: It doesn't think. It answers. Watch what it answers to. |
| `protocol.end` | LIRA: It judged us by rules someone wrote down. I want that page. |

### Chapter 2

| Scene | Line |
|---|---|
| `market.arrive` | LIRA: We call the Cities godless. I've never found who first wrote that, or why. |
| `market.ratborn` | LIRA: Ratborn. They're starving. Push them back and let them go. |
| `canal.arrive` | LIRA: A toll at every gate. Somebody keeps a ledger of all this. I'd like to read it. |
| `roofs.arrive` | ORION: Night Weavers keep these roofs. If you see two of one, one of them is not there. · then LIRA: Then I watch them both until one slips. |
| `docks.arrive` | LIRA: Every crate on this dock has a label. Labels are records too, if you read them. |
| `vault.wake` | CINDER KING: A scholar. Come to read my ledgers? ⚑4 · LIRA: Every page. Then I'll know who paid. · then the shared "price" line |
| `vault.end` | LIRA: Our seal, in his ledgers. I'm copying every page, before anyone decides what they mean. |
| `lamp.wake` | LIRA: He goes lamp by lamp, as if he's reading them off a list. |

### Chapter 3

| Scene | Line |
|---|---|
| `road.arrive` | LIRA: Dawnfaith land. I went in for records, and I'm coming back with a Foundry machine. |
| `bells.arrive` | LIRA: The hour bells. I've read of them ringing through floods and fires. Never of this. ⚑5 |
| `cloister.arrive` | LIRA: Every lamp here is lit with a prayer. I always wanted to know which part does the lighting. ⚑6 |
| `sworn.wake` | LIRA: Ask them what the oath says, word for word. I doubt they know. |
| `stair.arrive` | LIRA: The Choir Stair. Every hymn I know was sung on these steps once. |
| `oracle.wake` | LIRA: You've seen how it ends. I've only read how it began. Tell me the middle. |
| `oracle.end` | LIRA: She was certain, and she was afraid. I've never found one without the other. |

### Chapter 4

| Scene | Line |
|---|---|
| `approach.arrive` | LIRA: Half-built, over a drowned city. No record I've read mentions any of this. |
| `heart.end` | LIRA: You read the sun and wrote one answer. I've read too much to trust only one. |

## Decision 2 (made): her epilogue, "Writes it all down" (ALTERNATE, like the others)

She writes the record of what happened at the Engine, all of it, so people can read it before they pray over it. Her
line, then Orion's answer for `trusted`, then for `watched`:

- LIRA: I'm writing down what we saw at the Heart. All of it. Let them read it before they pray over it. ⚑7
- ORION (trusted): Write that I was there. I cannot lie, so check every line against me.
- ORION (watched): Write down what you saw me do. You watched closely enough.

Orion's trusted line closes her opening: she came for records and found one who cannot lie. His watched line is a
plain fact about the route.

## World claims to approve

1. **The Record Hall:** a place in the Foundry where it keeps its written records: orders, repairs, what it builds
   and why (`records.arrive`). It says nothing about what is in them, so what she has found stays UNKNOWN.
2. **Few people come there to read** (`records.orion`). This is Orion's observation; he claims only what he knows
   (WC-014).
3. **Lira has never read of a machine that chose** (`records.orion`). Her own reading only. It says nothing about
   whether Orion is conscious.
4. **The Cinder King knows a scholar on sight** (`vault.wake`). This is the same kind of claim as WC-031 to WC-033
   and Elyra's WC-037.
5. **The hour bells rang through floods and fires, as Lira has read** (`bells.arrive`). This is local history.
   It agrees with Seraphine's shipped line: "Once, everyone below knew the time by them."
6. **The cloister's lamps are lit with a prayer** (`cloister.arrive`). This sits beside the shipped "lit by hand"
   (Elyra) and "learned to read the light" (Seraphine). It does not say whether the prayer or the hand does the
   lighting, which is her question.
7. **Lira writes a record of the Engine** (epilogue). This is her intention. It says nothing about who reads it or
   how the faith takes it.

These approved claims are reused:

- Orion cannot lie (DEC-012).
- "The way out runs past the Protocol" and "the last door" (SH-002).
- The faith calls the Cities godless (Seraphine's shipped `market.arrive`).
- The Dawnfaith seal is in the Cinder King's ledgers (shipped `vault.end` for Seraphine and Valen).
- The Choir Stair was sung from (Seraphine's shipped `stair.arrive`).
- The Heart is halted, and the AI speaks (DEC-019, DEC-020).

## Guards kept

- No line names Seraphine, Valen, her rank or standing, a teacher, or an order of her own.
- No line uses magic, or says what her reading does. Her kit's lift is gameplay, not canon (DEC-032).
- No line says what she found before this journey. The pages she wants (`protocol.end`, `canal.arrive`) are pages she
  has not read yet.
- The faith never acts against her on screen. `vault.end` ("before anyone decides what they mean") is about
  interpretation, not about anyone burning anything.
- Her questions are never answered for her. `cloister.arrive` stays a question, and `heart.end` refuses the AI's
  single answer without giving one of her own.
- Her quote is echoed once, in `oracle.end`, and not spoken outright.

## What's left to the builder (after approval)

- `data/story/chapter1-4.json`: a `lira` branch in each of the 21 scenes and the epilogue, with
  `requires: {"lead": "lira"}`, chained before the fallback.
  - Same trap as Valen's and Elyra's: in `approach.arrive`, `heart.end` and `engine.epilogue`, Nimue's line has no
    `requires`, so splice Lira's in before it.
  - Scan every scene for `requires.lead`.
  - In `vault.wake`, the Cinder King's lead-specific line comes first.
- `data/story/chapter1.json`: the scenes `records.arrive` and `records.orion`.
- `data/levels/record_hall.json`: the opening level, sized like the Sun Gauges. Its enemies wake far enough away for
  one reading, so it teaches Recite. A test checks that the bot finishes it.
- `data/index.json`: a Dawnfaith faction entry for Lira (`opening: record_hall`). Remove `lira` from
  `GameScene.PREVIEW_LEADS`, so she stops borrowing Seraphine's route and her scenes play.
- New Game: a third card on the Dawnfaith's hero pick.
  - Three cards must fit iPhone landscape in the picker's existing 640-wide panel (`menu_overlay.gd` `_hero_pick`);
    check them on the simulator.
  - Her card shows the motive line above.
- Tests:
  - The new level and her route finish (bot).
  - Every scene resolves to a Lira line for `lead: lira`, and to the unchanged line for every other lead.
  - The hero pick shows three Dawnfaith cards and starts Lira.
  - The old Swift and Godot replays stay unchanged. Her own reference runs may move: re-record them in their own
    commit.
- Commit the missing `tests/test_lira.gd.uid` that Godot generates.
- The bible, after approval:
  - a DECISION_LOG entry with the creator's exact words;
  - `CANON.md` (the claims above);
  - `Characters/Lira.md` and `Characters/Orion.md`;
  - `Games/TheLastLight2D.md` (openings table, epilogues);
  - `Locations` (the Record Hall).
