# The Last Light: backlog

Carried over from the Swift game (`apps/game-proto`, tag `swift-final`). The Godot port is now the only codebase
that gets new content. Sources: the action-RPG spec (`game-proto/docs/superpowers/specs/2026-11-15-the-last-light-action-rpg-design.md`),
the cast sheet (`game-proto/docs/design/cast-sheet.md`), the universe bible (`game-proto/UniverseBible/`), and PRs #24 to #26.

## What the port has (checked 2026-11-19 against `swift-final`)

Nothing landed in Swift after the tag except a CI change for Xcode 27, so this is everything Swift had.

- **Heroes:** Caelen, Seraphine and Nimue as leads, Orion as the companion, and Nimue's decoy. Kits match Swift.
- **Chapters:**
  - **1, The Foundry:** three faction openings (Awakening, Sun Gauges, Undercroft), then the Foundry Yard, the
    Machine Hall, the Lock Works (puzzle), the Warden's Gate (mid-boss) and the Protocol.
  - **2, The Lantern Cities:** the Ember Market, the Toll Canal, the Lantern Roofs, Lamp Row (the Lamplighter,
    mid-boss), the Cinder Docks and the Cinder Vault (the Cinder King).
  - **3, The Dawnfaith:** the Pilgrim Road, the Bell Tower, the Sun Cloister, the Cloister Gate (the Sworn, twin
    mid-boss), the Choir Stair and the Oracle's Terrace (the Last Oracle).
- **Bosses:** the Line Warden, the Protocol (Judgement, Ascension, Execution), the Lamplighter, the Cinder King,
  the Sworn Shield and Sworn Spear, and the Last Oracle.
- **Enemies:**
  - The Foundry: Scrap Drone, Forged Soldier, Sentry Core, Dogma Frame.
  - The Lantern Cities: Ratborn, Lantern Gunner, Smuggler Brute, Night Weaver and its images.
  - The Dawnfaith: Zealot, Radiant Acolyte, Solar Guard, Halo Disciple.
  - The training dummy.
- **Levels:** levers, plates, gates and lamps, hazards, checkpoints, pickups, and partner hand-offs.
- **Story:** 35 scenes, decisions and lead-specific lines.
- **Proof:** 64 golden runs replay bit-exact against Swift, and every route is finishable by the autopilot.

## Finished 2026-12-22 (DEC-038)

The creator delegated the rest of the game before art and sound. Design and every ruling:
`docs/superpowers/specs/2026-12-22-finish-the-game-design.md`; balance: `docs/balance/2026-12-22-play-layer.md`.

- **The play layer:** `data/play/<level>.json`, written by `tools/gen_play.py`, is laid over a level when a person plays it
  (`Level.load_play`). The goldens load the bare level, so they never need re-recording for it.
- Ambush rooms in all 22 levels without a boss, the Stand-in, the Scaffold Crawler, the Last Stand, records, two new scenes.
- **Next: art, then sound.** Also open: the creator's verdict on what DEC-038 decided for them.

## Still to build (from the Swift plans)

1. **The final chapter: the Eclipse Engine.** Chapter 1 ends on it as a hook, and the boss roster names it the final
   boss ("a world without life"; mechanics: multi-stage, reality shifts).
   - Decided (DEC-016, DEC-017): a half-built structure over a drowned city, six levels, eclipse phases, personal
     epilogues.
   - Built (2026-11-25): the eclipse-phase mechanic in the sim (`tests/test_eclipse.gd`), its placeholder drawing,
     and all six levels (names, boss figures, cards and tips accepted as they stand, DEC-020): the Drowned Approach, the Scaffold Ways, the Still Quarter, the Mason's
     Span (mid-boss), the Corona Stair and the Heart (boss). Chapter 4 is in `index.json` for every lead and can be
     finished. Godot goldens cover each level walking and fighting (boss arenas: two fighting seeds).
   - Decided 2026-11-25 (DEC-019): the Heart is beaten and the AI speaks (option 2); the ten claims are approved;
     Chapter 4 was hidden until its lines were in (DEC-020) and is open again since 2026-11-25. The mechanism
     stays: `"hidden": true` on a chapter in `index.json` hides it, `--all-chapters` shows it.
   - Decided 2026-11-25 (DEC-020): voice A, every DRAFT-013 line, the ending line, the level names and the boss
     figures, cards and tips as they stand. The lines go into `data/story/chapter4.json`; then the chapter opens.
   - The three personal epilogues are in (DEC-021): they play after the chapter-end results screen.
   - **Chapter 4's story is done** (DEC-037, `docs/superpowers/specs/2026-12-19-chapter4-story-design.md`): six new
     scenes, one per level plus both boss intros (`scaffold.arrive`, `still.arrive`, `mason.wake`, `mason.end`,
     `corona.arrive`, `heart.wake`), a line for each of the 7 leads, and Orion's thread: he tells what he was built
     for after the Mason (WC-047). The story now runs to the last boss for every lead. The Stand-ins
     exist now, and the Still Quarter's scene plays beside the first of them (DEC-038).
   - Voice A on screen: builder machines on the Heart level's backdrop pillars light their eyes while
     the AI speaks (drawing only, no sim change). Figures accepted by the creator ("looks good", 2026-11-26).
   - Known, left as is:
     - A boss's leftover summons could still kill the lead after the boss fell. Fixed as people play it (DEC-038): they
       fall with it. The bare levels the goldens replay keep Swift's rule.
     - Walk-mode autopilot cannot shake a chaser while it waits for the rhythm. The Corona Stair drone at x 1100
       sits on a waiting landing; seeds 1-9 pass, but a level edit can expose it.
     - The Heart's balance is thin for Nimue: over seeds 1-30 every lead wins, but Nimue's closest win ends at 5 HP
       (Caelen 44, Seraphine 46). The Heart spends about 8% of a fight staggered (the Mason 5-7%).
     - Ledge play is unproven: the autopilot wins both boss fights, but nothing checks that it uses the arena
       ledges as shelter.
     - A player's own jump, or walking off an edge, can take them over gone ground, like any pit. Lunges and
       dodges on the ground stop at the edge for every hero, the player included; a swing in the air keeps the
       jump's carry (fixed 2026-11-26 after the Fable review).
2. **The other four heroes as playable kits:** Elyra (Engineer, Foundry: control and debuff), Valen (Paladin,
   Dawnfaith: tank and protect), Lira (Scholar, Dawnfaith: buff and strike) and Xaj (Broker, Lantern Cities: steal
   and burst; called Jax until DEC-022). The owner brief says all eight become playable.
   **Valen is first** (DEC-024): kit design in `docs/superpowers/specs/2026-12-03-valen-kit-design.md`, approved (DEC-025).
   **Kit built**; balance in `docs/balance/2026-12-03-valen.md`. **Story built** (DEC-026,
   `docs/superpowers/specs/2026-12-09-valen-story-design.md`): New Game → The Dawnfaith → Valen, opening at The Breach,
   his line in all 22 shared scenes, his epilogue. Still open: the creator's feel and pixel verdicts.
   **Elyra is next** (DEC-027): a second Foundry lead beside Caelen; her special is Rewire. Kit design in
   `docs/superpowers/specs/2026-12-10-elyra-kit-design.md`, approved (DEC-028). **Kit built**; balance
   in `docs/balance/2026-12-10-elyra.md`. **Story built** (DEC-029, `docs/superpowers/specs/2026-12-13-elyra-story-design.md`):
   New Game → The Foundry → Elyra, opening at The Repair Bay, her line in all 21 shared scenes, her epilogue.
   The Repair Bay is the hardest opening on health and stays so (DEC-030: "Harder = better").
   Still open: the creator's feel and pixel verdicts.
   **Lira** (DEC-031): a third Dawnfaith lead; her special is Recite. Kit design in
   `docs/superpowers/specs/2026-12-13-lira-kit-design.md`, approved (DEC-032). **Kit built**; balance in
   `docs/balance/2026-12-13-lira.md`. **Story built** (DEC-033, `docs/superpowers/specs/2026-12-16-lira-story-design.md`):
   New Game → The Dawnfaith → Lira, opening at The Record Hall, her line in all 21 shared scenes, her epilogue.
   The Dawnfaith's hero pick now has three cards. Still open: the creator's feel and pixel verdicts.
   **Xaj** (DEC-034): a second Lantern Cities lead beside Nimue; his special is Snatch. Kit design in
   `docs/superpowers/specs/2026-12-16-xaj-kit-design.md`, approved by delegation (defaults after a Fable review).
   **Kit built**; balance in `docs/balance/2026-12-17-xaj.md`. **Story built** (DEC-035,
   `docs/superpowers/specs/2026-12-19-xaj-story-design.md`): New Game → The Lantern Cities → Xaj, opening at The Front
   Gate, his line in all 21 shared scenes, his epilogue. The Lantern Cities now have a hero pick. Every hero but Orion
   now leads. His opening's look is approved (creator, 2026-12-19: "looks cool"; DEC-036). Still open: the creator's feel
   verdict.
3. **Progression** (spec 4.7): a short ability track per hero, unlocked by story progress, with no stat grinding.
   Design approved 2026-11-26 (`docs/superpowers/specs/2026-11-26-hero-progression-design.md`). **Slices 1 and 2
   built**: Caelen and Orion, abilities 1-3 and 10-12 (balance in `docs/balance/2026-11-26-progression-slice1.md`);
   Seraphine and Nimue, abilities 4-9 (balance in `docs/balance/2026-12-02-progression-slice2.md`).
   Names and card text approved (DEC-022, DEC-023). The five flagged fights stay as tuned (creator, 2026-12-03; see
   the slice 2 balance report). Next: the creator's feel and pixel verdicts.
4. **Personal epilogues** (spec 5): done for the game's ending (Chapter 4, DEC-021). Chapters 1-3 end on a single
   line, which is how they were designed.
5. **Bible verdicts:**
   - DRAFT-010 holds 9 PROPOSED world claims (Lantern Cities).
   - Character backstories are decided one character at a time (DEC-010).
6. **Art.** The owner has said it comes last (confirmed 2026-11-19). Saved for when it starts:
   - **Scenarios.** Each place is a distinct, playable space, not a backdrop. It introduces a memorable
     platforming mechanic, reveals something about its faction, and shows a different symptom of the world's
     decline. Mood references, one per region, are in `UniverseBible/ArtReferences/Scenarios/`.
   - **Characters, enemies and bosses.** The creator's concept sheets (hero roster cards, faction line-up, enemy
     overview, Foundry enemies with The Protocol's phases and attacks) set names, looks, roles and attacks. They
     are not on disk yet; save them into `UniverseBible/ArtReferences/` (see its README).
   - **How.** Godot draws, lights and animates the art but does not make it. The owner's plan: model and animate in
     Blender, then render sprite sheets or use the 3D models directly with a side-on camera. The simulation does not
     depend on the drawing, so either works. Painted scenario art becomes parallax layers; the playable ground is
     tiles and props that match the collision. Higgsfield is connected and can generate images and 3D (spend needs
     the owner's approval). A Meshy MCP would be a new agent tool, which the quarter's rules rule out.
7. **Release.**
   - The port ships under the "LastLight GdSpike" App Store Connect record, while the real record is "The Last
     Light - Chapter Zero" (`com.fernandocorreia.lastlight`). Move the bundle id over before strangers test it.
   - Steam once the game is done: $100 one-time per game, refunded after $1,000 gross.
8. **Technical leftovers:**
   - Android export, if wanted.
