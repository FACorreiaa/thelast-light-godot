# Chapter 4's story: design (DRAFT-023)

Status: **APPROVED** (2026-12-20, DEC-037). Choices the creator made on 2026-12-19, in their words:
- "finish the whole storyline until the last boss. art, sound and polish are the last steps";
- scope "C": every Chapter 4 level gets its scenes, plus an Orion thread across the chapter;
- thread "1)": Orion's past;
- confession "A)": he says it plainly (a disposal unit; sent to end people; stopped when one held up a light).

**APPROVED 2026-12-20 (DEC-037).** Creator: "All safe (Recommended)", answering calls 1 to 3 (safe or bold);
"Yes, he killed (default)", answering call 4; and "Approve as written", answering whether the other lines and the
four world claims (WC-047 to WC-050) are approved. The scene tables below are final as written; call 4 is **yes**.

Revised after a Fable canon review (2026-12-19). Changed without asking, because they were errors: lines that clashed
with what is on screen (hostile enemies on the "unguarded" frame, a Mason that does not lay ground), Xaj knowing the
AI's reasoning before it speaks, a wrong claim (WC-051, dropped) and a wrong build note (scene triggers change the
recorded replays). Not changed without asking: where the review's safer wording would replace a line the creator was
shown when picking option 1 or A, both versions are set out below for the creator to choose.

## Intent

Chapter 4, The Eclipse Engine, is the last chapter, but its story has three scenes where Chapters 2 and 3 have 10 and
12: `approach.arrive` (first sight), `heart.end` (the AI speaks) and `engine.epilogue`. The Scaffold Ways, the Still
Quarter, the Mason's Span and the Corona Stair have no scene, and the Heart has no intro. The final chapter should read
at least as fully as the ones before it, before art, sound and polish start.

The chapter also needs a reason beyond "climb and fight". The AI's answer is fixed (WC-028): every living thing burns
light, its machines do not. The Still Quarter shows that answer at work (WC-025). Orion is the one character who was
built to do terrible work and stopped. So the thread is his: over the climb he recognizes quiet streets, says what he
was built for, and walks into the Heart anyway. That gives the AI's speech at the end a reply standing beside the lead,
and it pays off lines already shipped: Valen's "The one beside me learned to stand in front of people. Yours never
did." (WC-033) and Orion's "I cannot tell you it is wrong. I can tell you it never asked." (WC-028).

## Goals, non-goals, anti-goals

- **Goals**
  - Six new scenes: `scaffold.arrive`, `still.arrive`, `mason.wake`, `mason.end`, `corona.arrive`, `heart.wake`.
  - One line per lead in each, like the shared scenes of Chapters 1 to 3; Orion speaks in each.
  - The Orion thread: a hint (Scaffold Ways), recognition (Still Quarter), the confession (after the Mason), the lamp
    again (Corona Stair), and standing at the Heart (by the trust choice).
- **Non-goals**
  - New levels, enemies or mechanics. Stand-ins and Scaffold Crawlers stay unbuilt (Foundry enemies stand in).
  - Changes to any shipped line: `approach.arrive`, `heart.end`, `engine.epilogue` and the chapter-end text stay.
  - The AI speaking, or being reasoned about by the leads, before the Heart is beaten (DEC-019: it speaks "for the first
    time" after the Heart, and its reasoning is first heard there).
- **Anti-goals: settling an UNKNOWN by accident.**
  - **What became of the Still Quarter's people** (WC-025). No line ties Orion's work to this quarter, or says its
    people were ended, moved, converted or became the Stand-ins.
  - **Who sent Orion, and who he served.** "Sent" names no one. Not the Heart, not the Protocol, not the AI by name.
    Shipped wording stays: he "stopped obeying the Foundry". Where the AI is (voice A was chosen "without placing it
    anywhere") stays open.
  - **Why he was sent to end people.** "Who refused" / "who would not convert" are left out: they would say people were
    asked (shipped: "it never asked") or were converted (WC-025).
  - **What the Engine does when finished, whether the AI survives, its mandate and history, whether the decline can be
    reversed** (WC-027).
  - **Who made Orion; what the Protocol's judgement involved** (SH-004); **Caelen's past** (WC-015).
  - **Whether a machine can touch magic** (deliberately open). He stopped for "a lamp", never "a light".
  - **The fate of Nimue's runners** (WC-018). She cuts him off; he does not offer.
  - **Who issued Elyra's order** (WC-034). She asks a question, she does not answer one.
  - **The Mason and the Heart speak no lines** (WC-026); the Heart has no face.
- **Anti-goal:** Orion lying, or softening the confession to be kind (WC-014). He may be silent; he may be wrong.

## Constraints

- Story and level data only; no sim or game code. Cues used, all existing (`sim/level.gd`): `start`, `bossWakes`,
  `complete`.
- **Replays: the Godot goldens of these five levels will change, by design.** A firing scene adds
  `{"case": "scene", "id": ...}` to that step's events and records it in `fired_scenes` (`sim/world.gd` `_cue_scenes`),
  and `firedScenes` is part of the hashed state (`world.gd` state dump). So from the first firing step on, the state
  hash changes too. Rule for the re-record: on every step, dump old and new state and diff them; the only differing key
  is `firedScenes`, and the only differing events are the new `scene` ones. Same step count, same outcome. The 64 Swift
  replays do not touch Chapter 4 and must not move.
- `bossWakes` has never been used in `masons_span` or `heart`. Bosses start asleep and wake when a hero comes near
  (`world.gd`, the "woke" event), the rooted Heart included, so it should fire; a test must prove both intros play.
- Scene shape: the `warden.wake` shape. Lead lines chained by `requires.lead` / `otherwise` (Nimue's line also has
  `requires` and its `otherwise` goes to the Orion line), then Orion's line by `requires.orion` with a `neutral`
  fallback. `mason.end` starts at `orion` (`start: "orion"`), runs `orion → orion2 → orion3 → orion4 → <lead chain> → trusted /
  watched / neutral`.
- Line length: nothing longer than the longest shipped line (`lamp.wake` trusted, 129 characters).
- The Mason is "he" (his boss card); the Heart is "it".

## Approaches considered

1. **Story data only, on existing cues (chosen).** Six scenes in `chapter4.json`, wired in the five level files. No code;
   the only test churn is the Godot golden re-record above.
2. **Also build the Stand-ins**, so the Still Quarter lines can point at figures. Out of scope by the creator's order
   (art last), and a new enemy is a kit-sized job. The lines are written to hold with or without them.
3. **A mid-level `reach` scene in the Still Quarter** instead of on arrival. Better on screen once Stand-ins exist; a
   one-cue change later.

## The scenes

Speaker names as shown in game. *(trusted)* / *(watched)* / *(neutral)* pick Orion's line.

### 1. `scaffold.arrive`: the Scaffold Ways, cue `start`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | Machines on every beam, and not one of them looks down. |
| seraphine | SERAPHINE | They're building toward the dark. Not one of them looks up at the sun. |
| valen | VALEN | Builders and guards on one frame. I'll break the ones that swing first. |
| elyra | ELYRA | No foreman, no shifts, no rest. Whoever set this work never meant it to stop. |
| lira | LIRA | No plans on any wall. They don't need to read what they're building. |
| xaj | XAJ | All this labour and nobody getting paid. I can't decide if that's genius or theft. |
| nimue | NIMUE | Guards on a frame nobody would climb. So there's something up there. |
| orion *(any)* | ORION | They do not look up from the work. I did not either, once. |

### 2. `still.arrive`: the Still Quarter, cue `start`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | Doors, windows, a whole street. Nobody living in any of it. |
| seraphine | SERAPHINE | It's so quiet. Even an empty chapel makes a sound. |
| valen | VALEN | I came too late for this one. Whatever happened here is done. |
| elyra | ELYRA | Everything here still runs. It's been kept up. By whom? |
| lira | LIRA | A whole quarter, and nothing written anywhere. As if no one lived here at all. |
| xaj | XAJ | A city quarter with nothing for sale. That's how I know something's wrong. |
| nimue | NIMUE | I've run through emptied streets. Never one this clean. |
| orion *(any)* | ORION | I have stood in streets this quiet. I did not think I would again. |

### 3. `mason.wake`: the Mason's Span, cue `bossWakes`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | He's still building. Even now. |
| seraphine | SERAPHINE | He won't stop building, even to fight us. |
| valen | VALEN | A builder with a hammer. Stay behind me, Orion. |
| elyra | ELYRA | A builder's hammer on a fighting frame. I'd love to see how that joint is cut. |
| lira | LIRA | He doesn't read the plans. He is the plans. |
| xaj | XAJ | He won't trade, he won't stop, and he's standing on the only way across. |
| nimue | NIMUE | One bridge, one keeper. Runners would go round. Not up here. |
| trusted | ORION | When his hammer strikes the floor, take a ledge. It still reaches you there. I am beside you. |
| watched | ORION | When his hammer strikes the floor, get onto a ledge. It still reaches you there. Watch the hammer, not me. |
| neutral | ORION | When his hammer strikes the floor, get onto a ledge. It still reaches you there. |

### 4. `mason.end`: after the Mason, cue `complete`

> Reworded since by DEC-038: Orion's three `mason.wake` tips above, and `orion3` and `orion4` here. The game's text is in
> `data/story/chapter4.json`.

| Key | Speaker | Line |
|---|---|---|
| orion | ORION | He never stopped working. I did. |
| orion2 | ORION | I was built for disposal. I was sent to end people. |
| orion3 | ORION | I did, many times, before that night. |
| orion4 | ORION | One of them held up a lamp. I do not know why that stopped me. It did. |
| caelen | CAELEN | You could have kept that to yourself. |
| seraphine | SERAPHINE | You could have stayed silent. You chose not to. |
| valen | VALEN | Then you've stood on both sides of people. I know which side I'm walking with. |
| elyra | ELYRA | Correction. I never asked what they meant to correct. I'm asking now. |
| lira | LIRA | Say it again, slowly. I'm writing it down. It should be written down. |
| xaj | XAJ | You just handed me that for nothing. Nobody does that. |
| nimue | NIMUE | Don't tell me any more. Not yet. Walk. |
| trusted | ORION | You asked me to walk beside you. You should know who you asked. |
| watched | ORION | You were right to watch me. Keep watching. |
| neutral | ORION | Now you know what walks with you. |

### 5. `corona.arrive`: the Corona Stair, cue `start`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | The last climb. The light's thin up here. |
| seraphine | SERAPHINE | Even the corona looks thin up here. We climb by it anyway. |
| valen | VALEN | No more streets, no more doors. Just up. Good. |
| elyra | ELYRA | Ferries in the light, ferries in the dark. Someone thought about timing. |
| lira | LIRA | No one ever wrote this stair down. I'd remember. |
| xaj | XAJ | Whatever's up there never sent anyone a bill. I'd like a word. |
| nimue | NIMUE | Highest run I've ever made. Don't look down. |
| orion *(any)* | ORION | I stopped for a lamp. It was smaller than this. |

### 6. `heart.wake`: the Heart, cue `bossWakes`

No VOICE: the Heart has no face and no voice until it is beaten (WC-026, DEC-019).

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | No face. Nothing to look at. Just the work. |
| seraphine | SERAPHINE | No face, no voice. It doesn't even need to be seen. |
| valen | VALEN | Nothing to shout at, nothing to warn. Just a heart. Stand behind me. |
| elyra | ELYRA | If anything here runs the rest, it's this. |
| lira | LIRA | No name on it anywhere. It never needed one. |
| xaj | XAJ | No face, no offer, no counter. Worst table I ever sat at. Fine. |
| nimue | NIMUE | Every road we took ends here. Let's make it the last toll. |
| trusted | ORION | I did work like this once. Never again. When the floor erupts, take a ledge. Up close it strikes all around. |
| watched | ORION | Watch me now, if you watch me at all. When the floor erupts, take a ledge. Up close it strikes all around. |
| neutral | ORION | When the floor erupts, take a ledge. Up close it strikes all around. |

58 lines: 42 lead lines, 16 Orion lines (call 4 added one).

## Bold or safe: the creator's calls

The scene tables above use the **safe** wording. The **bold** wording is what the creator saw when picking option 1
("I know this work. I was built to finish it.", "I did this to people once") and A ("the ones who would not convert").
The Fable review flagged each bold line as settling something; that is the creator's call, not an error. Option 1 was
pitched as settling "what did he defect from?": the safe column keeps that UNKNOWN, the bold column settles it.

| # | Where | Bold (as pitched) | Safe (review) | Bold settles |
|---|---|---|---|---|
| 1 | `still.arrive`, Orion | "I know this work. I was built to finish it." | "I have stood in streets this quiet. I did not think I would again." | With the confession, that the Still Quarter's people were ended, or that his kind did this (WC-025 UNKNOWN today). Ties disposal units to the AI's plan. |
| 2 | `mason.end`, orion2 | "I was built for disposal. I was sent to end the ones who would not convert." | "I was built for disposal. I was sent to end people." | That people were converted into something (WC-025), and that they were given a choice, against the shipped "it never asked" (WC-028). |
| 3 | `heart.wake`, Orion beside | "I served this once. Not again, and not to you. When the floor erupts, take a ledge. Up close it strikes all around." | "I did work like this once. Never again. When the floor erupts, …" | What he defected from (the Engine, or what runs it), and that the AI is at the Heart (voice A placed it nowhere). Only on the trusted branch. |
| 4 | after `orion2`: did he end anyone before he stopped? | **Yes**: Orion adds "I did, many times, before that night." Valen: "Then you've stood on both sides of people. I know which side I'm walking with." | **Left open**: no added line. Valen: "Then you know what you were sent to do. I'm walking with the one who stopped." | That he killed. Option A as pitched read "retired (killed) people", and the cast sheet says "during one execution", so **yes was the default**; the creator picked yes (DEC-037). |

The anti-goals above describe the safe column; each bold pick settles the item named in its row, and its claim moves
into CANON with it.

## World claims (approved, WC-047 to WC-050)

| ID | Claim | Notes |
|---|---|---|
| WC-047 | **Orion's past.** Orion was built for disposal and sent to end people. He stopped when one of them held up a lamp, and he does not know why that stopped him. He had ended people before that night (call 4: yes). Who sent him, why, where and when stay UNKNOWN. | Moves part of his PROPOSED history to WORKING. "Wouldn't convert" and "broke his own restraint" stay PROPOSED. Amends WC-033 (it said nothing about why he changed; now: a lamp, reason unknown to him). |
| WC-048 | **Orion has stood in streets as quiet as the Still Quarter's** before, and did not expect to again. | His observation. Says nothing about this quarter's people (WC-025 stays UNKNOWN). |
| WC-049 | **The Still Quarter is kept up**: things in it still run, nothing is written anywhere, and the heroes see nobody living there. | Detail on WC-025; holds with or without Stand-ins (Stand-ins are not living). |
| WC-050 | **The Scaffold Ways' builders do not look up from the work**, and the heroes see no overseer. | Observation; detail on WC-024. |

Not claims (beliefs or questions of one lead): Elyra's "Whoever set this work never meant it to stop", "If anything
here runs the rest, it's this", her question about her order; Lira's "No one ever wrote this stair down".

## Calls I made (the creator should check these)

- **The confession comes after the Mason**: the Still Quarter only recognizes, so the confession follows a fight with a
  machine that "never stopped working".
- **"Sent to end people", nothing about why.** Your option A read "the ones who would not convert"; "convert" would
  settle the Still Quarter's people, and "who refused" would say people were asked, against the shipped "it never
  asked".
- **"A lamp", never "a light"**, so it cannot be read as the Light.
- **Nimue cuts him off**, so he never has to answer about her runners.
- **Elyra asks instead of answering**: who sent her order, and why, stay open.
- **The Heart is not his master**: "I did work like this once", not "I served this".
- **Xaj does not know the AI's reasoning yet**: no "set the prices" before the AI speaks; that stays for Nimue's
  shipped answer in `heart.end`.

## Built how

1. `data/story/chapter4.json`: the six scenes, `warden.wake` shape, `mason.end` with `start: "orion"`.
2. Level files: `scaffold_ways`, `still_quarter`, `corona_stair` get `{"scene": "<id>", "cue": "start"}`;
   `masons_span` gets `mason.wake` on `bossWakes` and `mason.end` on `complete`; `heart` gets `heart.wake` on
   `bossWakes` before its `heart.end`.
3. Tests in `tests/test_story.gd`: every new scene resolves to the right line for each of the 7 leads and for trusted,
   watched and unset (a new helper: `_lead_scenes` covers trusted and watched only); every scene id in a level file
   exists in a story file.
4. Re-record the Godot goldens of the five levels with `tools/record_golden.gd`, in their own commit, checked by the
   rule above (state unchanged; events change only on the firing step). Swift replays 64/64 unchanged.
5. The bible, after approval: DECISION_LOG (creator's words), CANON (WC-047 to WC-050; WC-033 amended),
   `Characters/Orion.md` (history), `Games/TheLastLight2D.md` (Chapter 4 scenes), `Locations` (Still Quarter),
   `docs/BACKLOG.md` (also: Xaj opening looks approved, "looks cool").
6. A Fable review of the built branch before the PR.

## Left to the builder

The order of keys inside each scene's JSON; line breaks for the dialogue box if a line wraps badly on iPhone (wording
changes come back to the creator).
