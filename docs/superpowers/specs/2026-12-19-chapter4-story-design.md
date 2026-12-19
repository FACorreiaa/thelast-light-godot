# Chapter 4's story: design (DRAFT-023)

Status: **PROPOSED.** Choices the creator made on 2026-12-19, in their words:
- "finish the whole storyline until the last boss. art, sound and polish are the last steps";
- scope **C**: every Chapter 4 level gets its scenes, plus an Orion thread across the chapter;
- thread **1**: Orion's past;
- confession **A**: he says all three parts plainly (a disposal unit; sent to end people; stopped when one held up a light).

Every line below and every claim (WC-047 to WC-052) still needs the creator's verdict.

## Intent

Chapter 4, The Eclipse Engine, is the last chapter, but its story has three scenes where Chapters 2 and 3 have 10 and
12: `approach.arrive` (first sight), `heart.end` (the AI speaks) and `engine.epilogue`. The Scaffold Ways, the Still
Quarter, the Mason's Span and the Corona Stair have no scene, and the Heart has no intro. The final chapter should read
at least as fully as the ones before it, before art, sound and polish start.

The chapter also needs a reason to exist beyond "climb and fight". The AI's answer is fixed (WC-028): every living thing
burns light, its machines do not. The Still Quarter shows that answer at work (WC-025). Orion is the one character who
was built to serve it and stopped. So the thread is his: over the climb he recognizes the work, says what he was built
for and what he did, and walks into the Heart anyway. That gives the AI's speech at the end a reply standing beside the
lead, and it pays off lines already shipped: Valen's "The one beside me learned to stand in front of people. Yours never
did." (WC-033, heart.end) and Orion's "I cannot tell you it is wrong. I can tell you it never asked."

## Goals, non-goals, anti-goals

- **Goals**
  - Six new scenes: `scaffold.arrive`, `still.arrive`, `mason.wake`, `mason.end`, `corona.arrive`, `heart.wake`.
  - One line per lead in each, like the shared scenes of Chapters 1 to 3; Orion speaks in each.
  - The Orion thread: a hint (Scaffold Ways), recognition (Still Quarter), the confession (after the Mason), a call back
    to the light he stopped for (Corona Stair), and standing at the Heart (by the trust choice).
- **Non-goals**
  - New levels, enemies or mechanics. Stand-ins and Scaffold Crawlers stay unbuilt (Foundry enemies stand in).
  - Changes to any shipped line: `approach.arrive`, `heart.end`, `engine.epilogue` and the chapter-end text stay as
    approved.
  - The AI speaking before the Heart is beaten. DEC-019: it speaks "for the first time" after the Heart.
- **Anti-goals: settling an UNKNOWN by accident.**
  - **What became of the Still Quarter's people** (WC-025). No line says they were converted, killed, moved or became
    the Stand-ins. Orion says he ended people "who refused"; he does not say refused what, or that it happened here.
  - **What the Engine does when finished, whether the AI survives, its mandate and history, whether the decline can be
    reversed** (WC-027).
  - **Who made Orion** (Characters/Orion, UNKNOWN). Not Caelen, not the Protocol, not the AI by name.
  - **What the Protocol's judgement of him involved** (SH-004). He does not tie it to his stopping.
  - **Whether a machine can touch magic** (deliberately open). The light he stopped for is "a lamp": an object, not
    the Light.
  - **The fate of Nimue's runners** (WC-018). She does not ask him; he does not offer.
  - **Caelen's past** (WC-015, P-007: maker and made stays optional).
  - **The Mason and the Heart speak no lines** (WC-026); the Heart has no face.
- **Anti-goal:** Orion lying, or softening the confession to be kind (WC-014). He may be silent; he may be wrong.

## Constraints

- Story data only. Every cue already exists in `sim/level.gd`: `start`, `reach`, `bossWakes`, `complete`. No sim or
  game code changes, so no replay or golden moves.
- Scenes follow the shipped shape: lead lines chained by `requires.lead` / `otherwise`, ending at `nimue` (the last
  lead has no `requires`, as in `approach.arrive`), then Orion's line chosen by `requires.orion` with a `neutral`
  fallback (as in `warden.wake`).
- Boss intros keep their tactical line, like every other boss: Orion says how to fight it, in his own words, matching the
  boss cards (Mason: "When he strikes the floor, get onto a ledge. His hammer still reaches you there." Heart: "When the
  floor erupts, get onto a ledge. Up close it strikes all around.").
- Lines short enough for the dialogue box on iPhone (the longest shipped line is Valen's in `heart.end`).

## Approaches considered

1. **Story data only, on existing cues (chosen).** Six scenes in `chapter4.json`, wired in the five level files. No
   code, cheap to review, no replay risk.
2. **Also build the Stand-ins**, so the Still Quarter lines can point at figures. Out of scope by the creator's order
   (art last), and a new enemy is a kit-sized job. The lines are written to work with or without them.
3. **A mid-level `reach` scene in the Still Quarter** for the recognition, instead of on arrival. It lands better on
   screen once Stand-ins exist; on arrival it works now. Left as a later move (one cue change).

## The scenes

Speaker names as shown in game. `→` marks the next line; *(trusted)* / *(watched)* / *(neutral)* pick Orion's line.

### 1. `scaffold.arrive`: the Scaffold Ways, cue `start`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | Machines on every beam, and not one of them looks down. |
| seraphine | SERAPHINE | They're building toward the dark. Not one of them looks up at the sun. |
| valen | VALEN | Builders. They don't fight back. I don't like breaking things that don't fight back. |
| elyra | ELYRA | No foreman, no shifts, no rest. Whoever set this work never meant it to stop. |
| lira | LIRA | No plans on any wall. They don't need to read what they're building. |
| xaj | XAJ | All this labour and nobody getting paid. I can't decide if that's genius or theft. |
| nimue | NIMUE | Nobody's guarding the frame. Nobody needs to. Who'd climb it? |
| → orion *(any)* | ORION | They do not look up from the work. I did not either, once. |

### 2. `still.arrive`: the Still Quarter, cue `start`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | Doors, windows, a whole street. No one in any of it. |
| seraphine | SERAPHINE | It's so quiet. Even an empty chapel makes a sound. |
| valen | VALEN | I came too late for this one. Whatever happened here is done. |
| elyra | ELYRA | Everything here still runs. It's been kept up. By whom? |
| lira | LIRA | A whole quarter, and nothing written anywhere. As if no one lived here at all. |
| xaj | XAJ | A city quarter with nothing for sale. That's how I know something's wrong. |
| nimue | NIMUE | I've cleared streets before. Never like this. Clean, like no one ran. |
| → orion *(any)* | ORION | I know this work. I was built to finish it. |

### 3. `mason.wake`: the Mason's Span, cue `bossWakes`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | It's laying the bridge as we cross it. |
| seraphine | SERAPHINE | It won't stop building, even to fight us. |
| valen | VALEN | Finally, one that fights. Stay behind me, Orion. |
| elyra | ELYRA | It's building and fighting with the same arm. I'd love to see how that joint is cut. |
| lira | LIRA | It doesn't read the plans. It is the plans. |
| xaj | XAJ | It won't trade, it won't stop, and it's standing on the only way across. |
| nimue | NIMUE | One bridge, one keeper. I've paid my way past worse. Not this one. |
| → trusted | ORION | When the hammer falls, the floor goes with it. Take a ledge. I will keep its eye on me. |
| → watched | ORION | When the hammer falls, get onto a ledge. It can still reach you there. Watch the hammer, not me. |
| → neutral | ORION | When the hammer falls, get onto a ledge. It can still reach you there. |

### 4. `mason.end`: after the Mason, cue `complete`

| Key | Speaker | Line |
|---|---|---|
| orion | ORION | It never stopped working. I did. |
| orion2 | ORION | I was built for disposal. I was sent to end the people who refused. |
| orion3 | ORION | One of them held up a lamp. I do not know why that stopped me. It did. |
| caelen | CAELEN | You could have kept that to yourself. |
| seraphine | SERAPHINE | You could have kept that from me. You can't, can you. |
| valen | VALEN | Then you've stood on both sides of people. I know which side I'm walking with. |
| elyra | ELYRA | So that's what they sent me to correct. Not a fault. The stopping. |
| lira | LIRA | Say it again, slowly. I'm writing it down. It should be written down. |
| xaj | XAJ | You just handed me that for nothing. Nobody does that. |
| nimue | NIMUE | Don't tell me any more. Not yet. Walk. |
| → trusted | ORION | You asked me to walk beside you. You should know who you asked. |
| → watched | ORION | You were right to watch me. Keep watching. |
| → neutral | ORION | Now you know what walks with you. |

### 5. `corona.arrive`: the Corona Stair, cue `start`

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | The last climb. The light's thin up here. |
| seraphine | SERAPHINE | The corona is all the sun has left over this place. We climb by it. |
| valen | VALEN | No more streets, no more doors. Just up. Good. |
| elyra | ELYRA | Ferries in the light, ferries in the dark. Someone thought about timing. |
| lira | LIRA | Every step of this stair was built for something that isn't us. |
| xaj | XAJ | Up there's the thing that set the price on everyone. I'd like a word. |
| nimue | NIMUE | Highest run I've ever made. Don't look down. |
| → orion *(any)* | ORION | I stopped for a smaller light than this. |

### 6. `heart.wake`: the Heart, cue `bossWakes`

No VOICE: the Heart has no face and no voice until it is beaten (WC-026, DEC-019).

| Key | Speaker | Line |
|---|---|---|
| caelen | CAELEN | No face. Nothing to look at. Just the work. |
| seraphine | SERAPHINE | No face, no voice. It doesn't even need to be seen. |
| valen | VALEN | Nothing to shout at, nothing to warn. Just a heart. Stand behind me. |
| elyra | ELYRA | All of it runs from here. Stop this, and the frame stops. |
| lira | LIRA | No name on it anywhere. It never needed one. |
| xaj | XAJ | This is the one who set the prices. No face to bargain with. Fine. |
| nimue | NIMUE | Every road we took ends here. Let's make it the last toll. |
| → trusted | ORION | I served this once. Not again, and not beside you. When the floor erupts, take a ledge. Up close it strikes all around. |
| → watched | ORION | Watch me now, if you watch me at all. When the floor erupts, take a ledge. Up close it strikes all around. |
| → neutral | ORION | When the floor erupts, take a ledge. Up close it strikes all around. |

About 58 lines: 42 lead lines and 16 Orion lines.

## World claims (PROPOSED, WC-047 to WC-052)

| ID | Claim | Settles |
|---|---|---|
| WC-047 | **Orion's past.** Orion was built for disposal and sent to end people who refused. He stopped when one of them held up a lamp, and he does not know why that stopped him. Refused *what* stays UNKNOWN; where and when stay UNKNOWN. | His history: cast sheet PROPOSED → WORKING. "What did he defect from?" partly (from disposal work). |
| WC-048 | **Orion recognizes the Still Quarter's work** as the work he was built to finish. He does not say he worked there, or what became of its people (WC-025 stays UNKNOWN). | Ties the disposal units to the AI's plan (WC-007: "terrible cost to life"). |
| WC-049 | **The Still Quarter is kept up**: everything still runs, nothing is written anywhere, no one is in it. | Detail on WC-025; works with or without Stand-ins. |
| WC-050 | **The Scaffold Ways' builders never look up from the work**, and no one oversees them. | Detail on WC-024. |
| WC-051 | **The Mason builds and fights with the same arm**, and lays the bridge as the heroes cross. | Detail on WC-026 (gameplay already shows it). |
| WC-052 | **Elyra reads her order to bring Orion in "for correction"** as an order to correct his stopping. That is her reading; who issued the order stays UNKNOWN (WC-034). | Nothing outside her belief. |

## Calls I made (the creator should check these)

- **The confession comes after the Mason**, not in the Still Quarter: the Still Quarter only recognizes ("I know this
  work"), so the confession can follow a fight against a machine that "never stopped working".
- **"Refused", not "would not convert".** The cast sheet says "people who wouldn't convert". "Convert" would settle
  that the Still Quarter's people were made into machines, which WC-025 keeps UNKNOWN.
- **"A lamp", not "a light".** "Light" in this world can mean the Light (Seraphine's magic), and whether a machine can
  touch magic is deliberately open.
- **Nimue cuts him off.** If she asked about her runners, he would have to answer truthfully, and their fate is UNKNOWN
  (WC-018).
- **Elyra's line** is the boldest reading: it links her opening order to his stopping, as her belief only.
- **Valen's mason.end line** stays in step with his heart.end line ("learned to stand in front of people").
- **Orion's Scaffold Ways and Corona Stair lines** play for every lead and every trust choice; only the boss intros
  and the confession's last line branch by trust.

## Built how

1. `data/story/chapter4.json`: the six scenes above, keys as listed.
2. Level files: `scaffold_ways`, `still_quarter`, `corona_stair` get `{"scene": "<id>", "cue": "start"}`;
   `masons_span` gets `mason.wake` on `bossWakes` and `mason.end` on `complete`; `heart` gets `heart.wake` on
   `bossWakes` before its `heart.end`.
3. Tests (`tests/test_story.gd` or the story check in `run_tests.sh`): every new scene resolves to the right line for
   each of the 7 leads and for trusted, watched and unset; every scene id in a level file exists. No replay or golden
   should move; if one does, that is a bug.
4. The bible, after approval: DECISION_LOG (creator's words), CANON (WC-047 to WC-052), `Characters/Orion.md` (history
   to WORKING), `Games/TheLastLight2D.md` (Chapter 4 scenes), `Locations` (Still Quarter detail), `docs/BACKLOG.md`.
5. A Fable canon review of the built lines before the PR, as for every story.

## Left to the builder

The order of keys inside each scene's JSON; whether the story check lives in an existing test file; line breaks for the
dialogue box if a line wraps badly on iPhone (wording changes come back to the creator).
