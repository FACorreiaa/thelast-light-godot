# Xaj's story: design (DRAFT-022)

Status: **APPROVED (DEC-035, 2026-12-19).** The creator's words: "The Front Gate (Recommended)" for his opening,
"Gives something away (Recommended)" for his epilogue, "Approve as written" for his lines, his card and the Lantern
Cities faction card, and "Approve all four" for the world claims (WC-043 to WC-046). The kit's delegation (DEC-034)
covered his moves only; this approval covers his story.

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

- **Goal:** a player who finishes as Xaj sees a man who prices everything meet a partner with nothing to sell, and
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

## Decision 1 (made): his opening, "The Front Gate"

Three ways in were considered. Each lists what it would make true.

### A. The Front Gate (picked)

A new small level, **The Front Gate**: the Foundry's main gate and the ground just inside it, sized like the Sun
Gauges, leading into the Foundry Yard. Xaj walks in the front, because he has come to find out what the dark is
worth before anyone else does. The gate shuts behind him, so the way out runs past the Protocol, as Orion says.

It claims only that the Foundry has a front gate a person can walk through, that Orion has not seen anyone come in
that way, and that it shut behind Xaj. It says nothing about trade, debts, or what he sells. That is why it is
recommended: it claims the least.

### B. The Freight Lift (not picked)

He rides up the shaft the Foundry's crates go down, to see where the goods start. It is a good broker's entrance, but
it claims a freight lift that sends crates to the Cities, and it puts him beside Foundry goods in his first scene.
Players would read it as a hint of his secret trade with the machines (UNKNOWN).

### C. Nimue's Undercroft

Rejected. The Undercroft scenes are Nimue's, with no lead gate, and sharing her route implies a history with her
(UNKNOWN).

### The lines for A

Scene `gate.arrive` (start of level):

1. XAJ: The Foundry's front gate. I've never gone in the back way of anything, and I won't start here.
2. *(the gate shuts behind him)* XAJ: And it shuts behind me. No refunds, then. ⚑2
3. XAJ: Everyone's afraid of what's coming, and nobody can tell me what it's worth. I mean to find out first.

Scene `gate.orion` (where the others meet Orion):

1. ORION: You came in through the front gate. I have not seen anyone do that. ⚑1
2. XAJ: Few have my manners. And you haven't swung at me yet. Either you're a bargain or a trap.
3. ORION: I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.
4. XAJ: A machine asking for help. What are you offering?
5. ORION: Nothing you could sell. I know the way, and I will walk it with you.
6. XAJ: Then you're the first honest seller I've met all year.
7. Choice:
   - "Walk beside me. That's a fair price." → `orion: trusted`
     - ORION: Beside, then. I still own nothing.
     - XAJ: You keep saying that like it's a bad deal.
   - "Walk ahead. Free things cost the most." → `orion: watched`
     - ORION: Ahead. Count what I cost you. I would like to know the sum.

New Game card (Lantern Cities, Xaj):

| Field | Text |
|---|---|
| Title | The Broker *(ART)* |
| Quote | "Everything has a price. Even hope." *(ART)* |
| Motive | Walk in the Foundry's front gate. Find out what the dark is worth before anyone else does. |

The motive line is what he sets out to do, not what he finds.

## The 21 shared scenes

⚑ marks a line that rests on a world claim below.

### Chapter 1

| Scene | Line |
|---|---|
| `hall.enter` | XAJ: All this metal, standing still. I've never seen so much of anything with nobody haggling over it. |
| `locks.arrive` | XAJ: Somebody went to a lot of trouble over these doors. Nobody locks up what isn't worth something. |
| `warden.wake` | XAJ: Nothing gets past that one from the front, and it isn't taking offers. Pity. I had a good one. |
| `protocol.end` | XAJ: No offer, no counter, just a verdict. I've never trusted anything that won't haggle. |

### Chapter 2

| Scene | Line |
|---|---|
| `market.arrive` | XAJ: The Ember Market. Smile at everyone, Orion. Smiles are free, and that's why they work. |
| `market.ratborn` | XAJ: Ratborn. Pay them to leave and they come back hungrier. Drive them off. |
| `canal.arrive` | XAJ: Cheap enough that you pay, dear enough that you notice. That's a well-set rate. |
| `roofs.arrive` | ORION: Night Weavers keep these roofs. If you see two of one, one of them is not there. · then XAJ: Two for the price of one, and one's a fake. Oldest offer in the market. |
| `docks.arrive` | XAJ: The Cinder Docks. One man takes a cut of every crate. I'd give a lot to see his books. |
| `vault.wake` | CINDER KING: You walk in like a man with something to sell. Is it the machine? ⚑3 · XAJ: This one's not for sale. I'm as surprised as you are. · then the shared "price" line |
| `vault.end` | XAJ: Everyone who sold to him, written down and kept. That isn't a ledger. That's a hold. |
| `lamp.wake` | XAJ: No payment, no light, and he collects in person. Clever. I hate it. |

### Chapter 3

| Scene | Line |
|---|---|
| `road.arrive` | XAJ: Dawnfaith land. Their seal was in his books. Everyone who sells has a shop somewhere. |
| `bells.arrive` | XAJ: Bells that told everyone the hour for nothing. In the Cities, someone would charge you to listen. |
| `cloister.arrive` | XAJ: Lamps lit, and nobody standing by to charge for them. I don't understand this place. |
| `sworn.wake` | XAJ: An oath with no price in it, and two of them keeping it. I wouldn't know where to open the bidding. |
| `stair.arrive` | XAJ: Not one water-seller the whole way up. Someone's missing a trick. |
| `oracle.wake` | XAJ: They say you know how it ends. Name your price. I'm serious. |
| `oracle.end` | XAJ: She offered everyone the end and asked nothing for it. Even I'd have named a price. |

### Chapter 4

| Scene | Line |
|---|---|
| `approach.arrive` | XAJ: All this, built over a drowned city. I've priced a lot of things. I couldn't begin to price this. |
| `heart.end` | XAJ: You've counted what we cost. You never counted what we're worth. I'd fire a clerk for books like that. |

Notes on the closest lines:

- `vault.wake` ends on the shared "Everything has a price. Even light. Especially light." The Cinder King says it,
  not Xaj; it sits close to Xaj's quote on purpose. Xaj's own reply is the first time he refuses a sale. He calls
  Orion "this one", as no lead calls Orion "he" (whether Orion is conscious is UNKNOWN).
- `oracle.end` is the one echo of his quote, and the quote is not spoken outright.
- `heart.end` stays apart from Nimue's "You put a price on everyone and never asked if they'd sell" and from the
  "never asked" lines of Seraphine and Orion. Theirs are about consent; his is about bad books.
- `road.arrive` gives him a reason to go on, as every lead has one (WC-023). It reuses the approved Dawnfaith seal in
  the ledgers (WC-018).

## Decision 2 (made): his epilogue, "Gives something away" (ALTERNATE, like the others)

### A. Gives something away (picked)

He is going home to give something away. He doesn't say what, or to whom. It raises his question and doesn't answer
it.

- XAJ: I'm going home to give something away. Don't ask me what. I'm still haggling with myself. ⚑4
- ORION (trusted): You walked beside me and never sent a bill. I think you have started already.
- ORION (watched): Then give it where you cannot watch what happens next.

Two things to weigh before picking A:

- It sits near Nimue's ground: her PROPOSED twist ("gives the most light away") and her shipped epilogue ("Another
  road nobody charges for").
- Orion's watched line states Xaj's PROPOSED question almost word for word. Approving it makes that question his.

### B. Back to business (not picked)

He stays the man he was, and keeps the arc open for a later story.

- XAJ: I came to price the dark, and watched something else try to settle the bill. Now I've something to sell.
- ORION (trusted): Sell it cheaply. Most of them cannot pay.
- ORION (watched): I will watch who you sell it to.

B claims more than it seems: what he saw at the Heart becomes his next trade.

## World claims (approved: WC-043 to WC-046)

1. **The Foundry has a front gate a person can walk through, and Orion has not seen anyone come in that way**
   (`gate.orion`). Orion's own observation (WC-014). Who else uses the gate stays UNKNOWN.
2. **The front gate shut behind Xaj** (`gate.arrive`). Why it shut, and whether it opens again, stay UNKNOWN.
3. **The Cinder King reads a seller by his manner** (`vault.wake`). It does not say whether they have met, and the
   King does not use his name.
4. **Xaj means to give something away** (epilogue). His intention only. What, to whom, and whether he does, stay
   UNKNOWN.

These approved claims are reused:

- Orion cannot lie (DEC-012) and claims only what he knows (WC-014).
- "The way out runs past the Protocol" and "the last door" (SH-002).
- Light is something you buy; Ratborn; Night Weavers keep the roofs (WC-016).
- Every crate on the docks pays the Cinder King (WC-017).
- The ledgers carry a Dawnfaith seal; all three sold to him (WC-018).
- The hour bells told the time to everyone (Seraphine's shipped `bells.arrive`).
- The Choir Stair (Seraphine's shipped `stair.arrive`).
- The Oracle wanted it all over (Nimue's shipped `oracle.end`).
- The drowned city under the Engine (WC-028).
- The Heart is halted, and the AI speaks (DEC-019, DEC-020).

These rest on shipped lines that are still drafts (DRAFT-010 and DRAFT-011 in the decision log):

- The Lamplighter charges for light ("Light costs. This row hasn't paid.").
- The Sworn keep one oath together ("We swore it together." / "We keep it together.").

## Guards kept

- No line names Nimue, her runners, the Undercroft, a debt, a creditor, a client, or a thing he sells.
- No line puts him in the ledgers or keeps him out of them. `docks.arrive` and `vault.end` read the King's books from
  outside.
- No line uses magic or says how Snatch works. His kit is gameplay, not canon (DEC-034).
- No line says he knows the Cities' covert routes, or that anyone else sneaks into the Foundry.
- Orion never hints at Xaj's trade. His lines answer what Xaj says in front of him.
- The Cinder King's line names neither Xaj nor his trade. It says nothing about whether they have met.

## What's left to the builder (after approval)

- `data/story/chapter1-4.json`: an `xaj` branch in each of the 21 scenes and the epilogue, with
  `requires: {"lead": "xaj"}`, chained before the fallback.
  - Same trap as before: in `approach.arrive`, `heart.end` and `engine.epilogue`, Nimue's line has no `requires`, so
    splice Xaj's in before it.
  - Scan every scene for `requires.lead`.
  - In `vault.wake`, the Cinder King's lead-specific line comes first, then Xaj's reply, then `price`.
  - In `roofs.arrive`, Xaj's line follows Orion's neutral line, the way `lira2` does.
- `data/story/chapter1.json`: the scenes `gate.arrive` and `gate.orion`.
- `data/levels/front_gate.json`: the opening level, sized like the Sun Gauges, leading into the Foundry Yard. A
  closed gate stands at its left edge (drawn only; the gate shutting is the scene's second line). It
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
    shows the faction's text instead of Nimue's. It needs a `motive`, which it has never had; it follows the other
    two: "Two ways in. Choose your hero next." (my call, the same pattern as the Foundry's).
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
