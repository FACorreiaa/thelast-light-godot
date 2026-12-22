# Balance: the play layer (2026-12-22)

`tools/balance.gd --play`, the autopilot fighting with real health and damage, at each chapter's ability step. A win is the
whole level on one life each, with no retry from a checkpoint, so it is harsher than what a player gets. Six seeds a level.

Each cell is wins, then the lead's lowest health at the end of a win.

| Level | Caelen | Seraphine | Nimue | Valen | Elyra | Lira | Xaj |
|---|---|---|---|---|---|---|---|
| awakening | 6/6, 54 |  |  |  |  |  |  |
| sun_gauges |  | 6/6, 62 |  |  |  |  |  |
| undercroft |  |  | 5/6, 34 |  |  |  |  |
| breach |  |  |  | 6/6, 4 |  |  |  |
| repair_bay |  |  |  |  | 6/6, 32 |  |  |
| record_hall |  |  |  |  |  | 6/6, 78 |  |
| front_gate |  |  |  |  |  |  | 6/6, 44 |
| foundry_yard | 6/6, 23 | 6/6, 34 | 0/6 | 6/6, 32 | 6/6, 25 | 6/6, 23 | 0/6 |
| machine_hall | 6/6, 27 | 6/6, 48 | 2/6, 34 | 5/6, 48 | 6/6, 28 | 6/6, 36 | 4/6, 32 |
| lock_works | 6/6, 42 | 4/6, 86 | 5/6, 61 | 4/6, 96 | 4/6, 56 | 6/6, 54 | 5/6, 54 |
| ember_market | 6/6, 100 | 6/6, 90 | 6/6, 85 | 6/6, 122 | 6/6, 90 | 6/6, 80 | 6/6, 80 |
| toll_canal | 6/6, 100 | 6/6, 68 | 6/6, 69 | 6/6, 114 | 6/6, 90 | 6/6, 68 | 5/6, 80 |
| lantern_roofs | 6/6, 86 | 6/6, 68 | 5/6, 40 | 6/6, 98 | 6/6, 70 | 6/6, 64 | 6/6, 65 |
| cinder_docks | 6/6, 72 | 6/6, 58 | 6/6, 51 | 6/6, 66 | 6/6, 68 | 6/6, 42 | 6/6, 80 |
| pilgrim_road | 6/6, 100 | 6/6, 90 | 6/6, 85 | 6/6, 109 | 6/6, 80 | 6/6, 90 | 6/6, 80 |
| bell_tower | 6/6, 16 | 6/6, 48 | 6/6, 45 | 4/6, 66 | 6/6, 24 | 6/6, 30 | 6/6, 11 |
| sun_cloister | 6/6, 100 | 6/6, 90 | 6/6, 68 | 6/6, 103 | 6/6, 90 | 6/6, 90 | 6/6, 80 |
| choir_stair | 6/6, 81 | 6/6, 69 | 6/6, 37 | 6/6, 57 | 6/6, 42 | 6/6, 49 | 6/6, 71 |
| eclipse_approach | 6/6, 64 | 6/6, 72 | 4/6, 63 | 6/6, 60 | 6/6, 60 | 6/6, 36 | 6/6, 44 |
| scaffold_ways | 6/6, 74 | 6/6, 62 | 5/6, 25 | 6/6, 64 | 6/6, 58 | 6/6, 34 | 6/6, 34 |
| still_quarter | 6/6, 100 | 6/6, 90 | 6/6, 73 | 6/6, 116 | 6/6, 90 | 6/6, 90 | 6/6, 66 |
| corona_stair | 6/6, 84 | 6/6, 48 | 5/6, 25 | 6/6, 26 | 6/6, 46 | 6/6, 32 | 6/6, 32 |

**Foundry Yard, Nimue and Xaj (0/6):** not the ambush. They lose it without the layer too: the autopilot misses the jump
over the pits at x 2300 and 2440 again and again. With health to spare both get through.

Measured again after the walls of a shut room began keeping out whoever was left outside (after build 0.2 (9)).

**The curve.** The first pass had Machine Hall as the hardest level in the game and Chapters 2 to 4 barely hurting anyone.
Its rooms are smaller now, and the later chapters' fuller. The Still Quarter is the quietest on purpose.

## The Mason, with a Crawler beside his drones

Ten seeds, step 3. Wins, lowest health, mean frames.

| Lead | As played (two drones and a Crawler) | The recorded level (two drones) |
|---|---|---|
| Caelen | 10/10, 66, 1074 | 10/10, 66, 1041 |
| Seraphine | 10/10, 60, 1248 | 10/10, 60, 1162 |
| Nimue | 10/10, 25, 1327 | 10/10, 55, 1123 |
| Valen | 10/10, 76, 1222 | 10/10, 66, 1157 |
| Elyra | 10/10, 56, 1173 | 10/10, 56, 1098 |
| Lira | 10/10, 42, 1110 | 10/10, 42, 1059 |
| Xaj | 10/10, 46, 1208 | 10/10, 46, 1161 |

Crawlers *instead* of drones were tried first and left every hero healthier than the approved fight, so they join instead.

## The Last Stand

`DemoBot`, eight seeds, stopped after twelve minutes. Waves reached: fewest, middle, most.

| Lead | New hero (step 0) | Every ability (step 3) |
|---|---|---|
| Caelen | 20, 30, 36 | 35, 40, 50 |
| Seraphine | 20, 39, 41 | 20, 49, 50 |
| Nimue | 13, 20, 21 | 20, 30, 40 |
| Valen | 20, 26, 30 | 20, 32, 37 |
| Elyra | 10, 20, 30 | 20, 40, 50 |
| Lira | 26, 28, 30 | 20, 40, 45 |
| Xaj | 12, 25, 30 | 21, 30, 40 |
