# Xaj's story: design (DRAFT-022)

Status: **PROPOSED, awaiting the creator's picks and approval.** Nothing here is canon until the creator approves it;
the approval and the creator's exact words go in `UniverseBible/DECISION_LOG.md`. The kit's delegation (DEC-034,
"go with your recommended defaults") covered his moves only, not his story.

## Intent

DEC-034 made Xaj a second Lantern Cities lead beside Nimue, with Orion as his partner, and his kit is built (PR #13).
His opening, his lines, his epilogue, and why he walks with Orion are still UNKNOWN. Today he plays Nimue's route
with no scenes (`PREVIEW_LEADS`). This spec gives him what every other lead has, so he can go on the New Game screen:

1. an opening that ends on the same `orion: trusted` / `watched` choice as the others;
2. one line in each of the 21 shared scenes that branch per lead;
3. a personal epilogue;
4. his card on a Lantern Cities hero pick. That pick is new: with one lead the faction card starts Nimue at once
   (`GameApp.pick_faction`), so the Lantern Cities gain the same hero step as the Foundry and the Dawnfaith.

The draft follows the cast sheet (PROPOSED, `Characters/Xaj.md`): charming and transactional, knows everyone's
price, wants to come out ahead. His quote (ART): "Everything has a price. Even hope." His question (PROPOSED): *Can
someone who treats every bond as a transaction learn to give without controlling the outcome?*

## Goals, non-goals, anti-goals

- **Goal:** a player who finishes as Xaj sees a man who prices everything meet a partner who offers nothing, and
  end the route wanting to give something away. The question is raised, not answered.
- **Goal:** his voice is distinct from the other six leads:
  - Caelen is uneasy and searching.
  - Seraphine is wry and warm.
  - Nimue is street-sharp: routes, runners, tolls, who took what.
  - Valen is blunt and protective.
  - Elyra is practical, and talks in faults and fixes.
  - Lira is curious and exact, and talks in records and questions.
  - **Xaj** is charming and easy. He talks in offers, prices, bargains and what a thing is worth, and he means
    about half of it.
- **Goal:** his opening differs from Nimue's. Nimue goes *under* the Foundry to take her runners back. Xaj walks in
  *the front* to see what the dark is worth.
- **Non-goal:** new levels beyond his opening, new enemies, new mechanics, changes to the other leads' lines.
- **Anti-goals:** settling anything UNKNOWN by accident.
  - **His trade with the machines.** No line says what he buys or sells, from whom, or that he has dealt with the
    Foundry. He never says "I sell light" either: that is the cast sheet's, still PROPOSED.
  - **His debts.** No line says he owes anyone, or that anyone owes him.
  - **Who was buying (WC-018).** He is neither named nor cleared as the one who sold to the other side. He is not
    in the ledgers, and not proven absent from them.
  - **His history with Nimue.** No Nimue, no runners, no Undercroft. They never meet in his route.
  - **The PROPOSED arc** ("risks his market position to expose an exploitative trade system"). Nothing here exposes
    a trade. That stays for a later story to use or drop.
- **Anti-goal:** Orion hinting at Xaj's trade. Orion says only what he knows (WC-014) and cannot lie (DEC-012).

## Decision 1 (yours): his opening

Three ways in were considered. Each lists what it would make true.

### A. The Front Gate (recommended)

A new small level, **The Front Gate**: the Foundry's main gate and the ground just inside it, sized like the Sun
Gauges, leading into the Foundry Yard. Everyone else sneaks in. Xaj walks in the front, because he has come to put a
price on the dark before anyone else does.

It claims only that the Foundry has a front gate a person can walk through, and that few come in that way. It says
nothing about trade, debts, or what he sells. That is why it is recommended: it claims the least.

### B. The Freight Lift

He rides up the shaft the Foundry's crates go down, to see where the goods start. It is a good broker's entrance, but
it claims a freight lift that sends crates to the Cities, and it puts him beside Foundry goods in his first scene.
Players would read it as a hint of his secret trade with the machines (UNKNOWN).

### C. Nimue's Undercroft

Rejected. The Undercroft scenes are Nimue's, with no lead gate, and sharing her route implies a history with her
(UNKNOWN).

### The lines for A

Scene `gate.arrive` (start of level):

1. XAJ: The Foundry's front gate. Everyone else sneaks in. I like to be seen arriving.
2. XAJ: Everyone's afraid of the dark, and nobody's put a price on it yet. I mean to be first. ⚑1

Scene `gate.orion` (where the others meet Orion):

1. ORION: You came in through the front. Few do. ⚑2
2. XAJ: Few have my manners. And you don't swing like the others. Either you're a bargain or a trap.
3. ORION: I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.
4. XAJ: A machine asking for help. What are you offering?
5. ORION: Nothing. I have nothing to offer.
6. XAJ: Then you're the first honest seller I've met all year.
7. Choice:
   - "Walk beside me. Nothing's a fair price." → `orion: trusted`
     - ORION: Beside, then. I still have nothing to give you.
     - XAJ: You keep saying that like it's a bad deal.
   - "Walk ahead. Free things cost the most." → `orion: watched`
     - ORION: Ahead. Count what I cost you, then. You will find nothing to count.

New Game card (Lantern Cities, Xaj):

| Field | Text |
|---|---|
| Title | The Broker *(ART)* |
| Quote | "Everything has a price. Even hope." *(ART)* |
| Motive | Walk in the Foundry's front gate. Put a price on the dark before anyone else does. |

The motive line is what he sets out to do, not what he finds.

## The 21 shared scenes

⚑ marks a line that rests on a world claim below.

### Chapter 1

| Scene | Line |
|---|---|
| `hall.enter` | XAJ: All this metal, standing still. In the Cities someone would already be selling it by the pound. |
| `locks.arrive` | XAJ: A lock's only a price nobody's paid yet. Let's see what this one wants. |
| `warden.wake` | XAJ: Some guards you can bribe. That one doesn't look like it takes coin. |
| `protocol.end` | XAJ: It judged us by rules and wouldn't hear an offer. I've never trusted anything that won't haggle. |

### Chapter 2

| Scene | Line |
|---|---|
| `market.arrive` | XAJ: Home. Smile at everyone. Smiles are free, and that's why they work. |
| `market.ratborn` | XAJ: Ratborn. Pay them to leave and they come back hungrier. Drive them off. |
| `canal.arrive` | XAJ: A fee at every gate. Whoever set these rates knows their business. |
| `roofs.arrive` | ORION: Night Weavers keep these roofs. If you see two of one, one of them is not there. · then XAJ: Two for the price of one, and one's a fake. I know that trick. |
| `docks.arrive` | XAJ: The Cinder Docks. Every crate here pays the Cinder King. I'd give a lot to see his books. |
| `vault.wake` | CINDER KING: A broker, walking with a Foundry machine. Come to sell it to me? ⚑3 · XAJ: He's not for sale. Name a price for anything else. · then the shared "price" line |
| `vault.end` | XAJ: Every price in the Cities, in one man's hand. That isn't a ledger. That's a leash. |
| `lamp.wake` | XAJ: The Lamplighter, selling the dark street by street. Clever. I hate it. |

### Chapter 3

| Scene | Line |
|---|---|
| `road.arrive` | XAJ: Dawnfaith land. Prayers are free here. I've never trusted anything that's free. |
| `bells.arrive` | XAJ: Bells that told everyone the hour for nothing. In the Cities, someone would charge you to listen. |
| `cloister.arrive` | XAJ: Lamps lit, and nobody standing by to charge for them. I don't understand this place. |
| `sworn.wake` | XAJ: Two sworn to each other. That's the hardest deal there is to break. |
| `stair.arrive` | XAJ: The Choir Stair. A long way up, and nobody selling water. Someone's missing a trick. |
| `oracle.wake` | XAJ: You've seen how it ends. That's the one thing I've never found a way to buy. |
| `oracle.end` | XAJ: She took their hope and never charged them for it. Even I'd have named a price. |

### Chapter 4

| Scene | Line |
|---|---|
| `approach.arrive` | XAJ: All this, built over a drowned city, and nobody's ever seen the bill. Who's paying for it? |
| `heart.end` | XAJ: A trade nobody agreed to isn't a trade. Where I come from, we call that theft. |

Notes on the closest lines:

- `vault.wake` ends on the shared "Everything has a price. Even light. Especially light." The Cinder King says it,
  not Xaj; it sits close to Xaj's quote on purpose. Xaj's own reply is the first time he refuses a sale.
- `oracle.end` is the one echo of his quote ("Even hope"), and is not spoken outright.
- `heart.end` stays apart from Nimue's "You put a price on everyone and never asked if they'd sell." Hers is about
  being priced; his is about a trade with no consent.
- `approach.arrive` asks who pays. It is a question, like the others' first sight of the Engine; it answers nothing
  about WC-018.

## Decision 2 (yours): his epilogue (ALTERNATE, like the others)

### A. Gives something away (recommended)

He is going home to give something away. He doesn't say what, or to whom. It raises his question and doesn't answer
it.

- XAJ: I'm going home to give something away. Don't ask me what. I'm still haggling with myself. ⚑4
- ORION (trusted): You took me on for nothing. You have given something away already.
- ORION (watched): Then give it where you cannot watch what happens next.

Orion's trusted line closes the opening: Orion offered nothing and Xaj took him anyway. His watched line is the
question itself, put plainly.

### B. Back to business

He stays the man he was, and keeps the arc open for a later story.

- XAJ: The dark had a price after all. I was there when it was paid. Now I've something to sell.
- ORION (trusted): Sell it cheaply. Most of them cannot pay.
- ORION (watched): I will watch who you sell it to.

B claims more than it seems: "what he knows" becomes his next trade.

## World claims to approve (for opening A and epilogue A)

1. **Nobody has priced the dark yet**, as Xaj sees it (`gate.arrive`). His view only; it says nothing about what is
   bought or sold.
2. **The Foundry has a front gate a person can walk through, and few come in that way** (`gate.arrive`,
   `gate.orion`). Orion's observation; he claims only what he knows (WC-014). Why the gate stands open, and who else
   uses it, stay UNKNOWN.
3. **The Cinder King knows a broker on sight** (`vault.wake`). The same kind of claim as WC-032, WC-036 and WC-040.
   It says nothing about any dealings between them, and the King does not use his name.
4. **Xaj means to give something away** (epilogue). His intention only. What, to whom, and whether he does, stay
   UNKNOWN.

These approved claims are reused:

- Orion cannot lie (DEC-012) and claims only what he knows (WC-014).
- "The way out runs past the Protocol" and "the last door" (SH-002).
- Light is something you buy; Ratborn; Night Weavers keep the roofs (WC-016).
- Every crate pays the Cinder King (Nimue's shipped `docks.arrive`).
- The Lamplighter sells the dark (Nimue's shipped `lamp.wake`: "Tonight he's charging the other way").
- The hour bells told the time to everyone (Seraphine's shipped `bells.arrive`).
- The Sworn are a pair bound to each other (Nimue's shipped `sworn.wake`).
- The Choir Stair (Seraphine's shipped `stair.arrive`).
- The drowned city under the Engine (WC-028).
- The Heart is halted, and the AI speaks (DEC-019, DEC-020).

## Guards kept

- No line names Nimue, her runners, the Undercroft, a debt, a creditor, a client, or a thing he sells.
- No line puts him in the ledgers or keeps him out of them. `docks.arrive` and `vault.end` read the King's books from
  outside.
- No line uses magic or says how Snatch works. His kit is gameplay, not canon (DEC-034).
- `hall.enter` ("someone would already be selling it") says what the Cities would do, not what he has done.
- Orion never hints at Xaj's trade. His lines answer what Xaj says in front of him.
- The Cinder King's line names a broker, not Xaj.

## What's left to the builder (after approval)

- `data/story/chapter1-4.json`: an `xaj` branch in each of the 21 scenes and the epilogue, with
  `requires: {"lead": "xaj"}`, chained before the fallback.
  - Same trap as before: in `approach.arrive`, `heart.end` and `engine.epilogue`, Nimue's line has no `requires`, so
    splice Xaj's in before it.
  - Scan every scene for `requires.lead`.
  - In `vault.wake`, the Cinder King's lead-specific line comes first, then Xaj's reply, then `price`.
  - In `roofs.arrive`, Xaj's line follows Orion's neutral line, the way `lira2` does.
- `data/story/chapter1.json`: the scenes `gate.arrive` and `gate.orion`.
- `data/levels/front_gate.json`: the opening level, sized like the Sun Gauges, leading into the Foundry Yard. It
  teaches Snatch: early enemies come one at a time with a swing slow enough to read, so a first Snatch is easy. A
  test checks that the bot finishes it and snatches at least once.
- `data/index.json`: Xaj in chapter 1's `route` (`front_gate` first) and the other chapters' routes (Nimue's levels),
  and a Lantern Cities faction entry for him (`opening: front_gate`).
- `GameScene.PREVIEW_LEADS` becomes empty. Check what reads it:
  - `tests/test_xaj.gd:57` (expects the preview) changes to "no longer a preview lead", as Lira's did.
  - `tests/test_flow.gd:795` already skips when it is empty.
  - `tests/test_levels.gd:74` adds its keys to the route list; with Xaj in `route` it still covers him.
  - `game/story_presenter.gd` and `game/game_app.gd` mute stories for preview leads.
  Keep the dictionary and its code for the next preview hero.
- New Game:
  - `menu_overlay.gd` `FACTION_CARDS`: `lanternCities` leads become `["nimue", "xaj"]`.
  - Choosing the Lantern Cities now opens a hero pick, with two cards, instead of starting Nimue. The faction card
    shows the faction's text, as the Foundry's and the Dawnfaith's do, instead of Nimue's.
  - Check two cards in the 640-wide panel on the simulator ("LastLight iPhone" only).
  - His card shows the motive line above.
- Tests:
  - The new level and his route finish (bot).
  - Every scene resolves to an Xaj line for `lead: xaj`, and to the unchanged line for every other lead.
  - The Lantern Cities pick shows two cards and starts Xaj; Nimue still starts from her card.
  - The old Swift and Godot replays stay unchanged. His ten reference runs may move: re-record them in their own
    commit, and the old ones stay as they are.
- The bible, after approval:
  - a DECISION_LOG entry with the creator's exact words;
  - `CANON.md` (the claims above, as WC-043 onward);
  - `Characters/Xaj.md` and `Characters/Orion.md`;
  - `Games/TheLastLight2D.md` (openings table, epilogues, the Xaj row);
  - `Locations` (the Front Gate).
