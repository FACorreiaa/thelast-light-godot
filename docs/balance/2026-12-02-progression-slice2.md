# Balance: progression slice 2 (Seraphine + Nimue), 2026-12-03, after the final review's fixes

`tools/balance.gd -- --seeds=10` at 9463a79. Real health and damage, autopilot fighting. "Lowest HP" is the lead's health at the end of the closest win. Every row now carries the lead's own abilities and Orion's.

Flags (proposals for the creator; nothing is retuned):

- "retune?": the lowest HP more than doubles from step 0 to the chapter step.
- "worse?": a step row loses a win, or its lowest HP falls below half of step 0's (an ability that costs, such as Shelter spending Seraphine's heal on a ward).

| Level | Lead | Step | Wins | Lowest HP | Mean frames | Flag |
|---|---|---|---|---|---|---|
| protocol | caelen | 0 | 10/10 | 60 | 1788 |  |
| protocol | seraphine | 0 | 10/10 | 72 | 2529 |  |
| protocol | nimue | 0 | 10/10 | 17 | 2440 |  |
| wardens_gate | caelen | 0 | 10/10 | 50 | 1339 |  |
| wardens_gate | seraphine | 0 | 10/10 | 54 | 1658 |  |
| wardens_gate | nimue | 0 | 10/10 | 49 | 1293 |  |
| lamp_row | caelen | 0 | 10/10 | 66 | 2051 |  |
| lamp_row | caelen | 1 | 10/10 | 66 | 1319 |  |
| lamp_row | seraphine | 0 | 10/10 | 67 | 2368 |  |
| lamp_row | seraphine | 1 | 10/10 | 73 | 1449 |  |
| lamp_row | nimue | 0 | 10/10 | 51 | 1692 |  |
| lamp_row | nimue | 1 | 10/10 | 85 | 1120 |  |
| cinder_vault | caelen | 0 | 10/10 | 62 | 2093 |  |
| cinder_vault | caelen | 1 | 10/10 | 84 | 1586 |  |
| cinder_vault | seraphine | 0 | 10/10 | 74 | 2662 |  |
| cinder_vault | seraphine | 1 | 10/10 | 84 | 1706 |  |
| cinder_vault | nimue | 0 | 10/10 | 69 | 2154 |  |
| cinder_vault | nimue | 1 | 10/10 | 63 | 1816 |  |
| cloister_gate | caelen | 0 | 10/10 | 11 | 1596 |  |
| cloister_gate | caelen | 2 | 10/10 | 40 | 1140 | retune? |
| cloister_gate | seraphine | 0 | 9/10 | 13 | 1815 |  |
| cloister_gate | seraphine | 2 | 10/10 | 62 | 1200 | retune? |
| cloister_gate | nimue | 0 | 10/10 | 0 | 1483 |  |
| cloister_gate | nimue | 2 | 10/10 | 21 | 1127 | retune? |
| oracles_terrace | caelen | 0 | 10/10 | 40 | 1931 |  |
| oracles_terrace | caelen | 2 | 10/10 | 40 | 1690 |  |
| oracles_terrace | seraphine | 0 | 10/10 | 61 | 2556 |  |
| oracles_terrace | seraphine | 2 | 10/10 | 83 | 1750 |  |
| oracles_terrace | nimue | 0 | 10/10 | 70 | 2133 |  |
| oracles_terrace | nimue | 2 | 10/10 | 55 | 1776 |  |
| masons_span | caelen | 0 | 10/10 | 40 | 1372 |  |
| masons_span | caelen | 3 | 10/10 | 66 | 1041 |  |
| masons_span | seraphine | 0 | 10/10 | 48 | 1644 |  |
| masons_span | seraphine | 3 | 10/10 | 60 | 1162 |  |
| masons_span | nimue | 0 | 10/10 | 19 | 1468 |  |
| masons_span | nimue | 3 | 10/10 | 55 | 1123 | retune? |
| heart | caelen | 0 | 10/10 | 44 | 1997 |  |
| heart | caelen | 3 | 10/10 | 84 | 1577 |  |
| heart | seraphine | 0 | 10/10 | 64 | 2403 |  |
| heart | seraphine | 3 | 10/10 | 78 | 1754 |  |
| heart | nimue | 0 | 10/10 | 21 | 2209 |  |
| heart | nimue | 3 | 10/10 | 57 | 1701 | retune? |

## Reading

- No "worse?" row: no lead loses a win or half its margin at its chapter step.
- The "retune?" rows are the same five as slice 1's (cloister_gate for all three leads; masons_span and heart for Nimue). They are still the creator's call; slice 2 adds none.
- Step-0 rows match slice 1's exactly (the step-0 sim is unchanged).
- Against slice 1's step rows, which carried only Orion's abilities, 11 of the 12 Seraphine and Nimue rows win faster.
  The exception is Nimue at cinder_vault (1646 to 1816 frames).
- Lowest HP is mixed (slice 1 to slice 2):
  - Seraphine: up at cinder_vault (68 to 84), cloister_gate (45 to 62) and heart (68 to 78); down at masons_span
    (74 to 60); level at lamp_row and oracles_terrace.
  - Nimue: up at masons_span (53 to 55) and heart (45 to 57); down at cinder_vault (69 to 63), cloister_gate (36 to 21)
    and oracles_terrace (74 to 55); level at lamp_row.
- Nimue's drops are the autopilot's play with her abilities. The cause was not measured, and "worse?" does not catch
  them because it compares with step 0, not with slice 1.

## Decision (creator, 2026-12-03): nothing is retuned

The five "retune?" rows were measured again over 40 seeds each (autopilot, real health and damage), because the flag
rests on the single worst win of 10. Median is the lead's health at the end of a typical win.

| Fight | Lead | Losses, step 0 to chapter step | Median health | Lowest win at the chapter step |
|---|---|---|---|---|
| cloister_gate | Caelen | 2 to 0 | 48 to 68 of 100 | 29 |
| cloister_gate | Seraphine | 3 to 0 | 43 to 74 of 90 | 43 |
| cloister_gate | Nimue | 2 to 0 | 18 to 48 of 85 | 20 |
| masons_span | Nimue | 0 to 0 | 61 to 85 of 85 | 53 |
| heart | Nimue | 0 to 0 | 57 to 69 of 85 | 49 |

- The creator left cloister_gate (all three leads) and the Heart as they are, and kept the Mason at 520 health.
- If the Mason feels too easy in play: 598 (+15%) took Nimue's median from 85 to 69 with 40 wins of 40.
