#!/usr/bin/env python3
"""Writes data/play/<level>.json, the play layer over each level (Level.load_play).

One table to read and retune instead of 26 files. Ambushes are (x0, x1, floor y, waves); a wave is a list of
(kind, x), x a fraction of the way from x0 to x1. Floors and gaps are checked by tests/test_play.gd.
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHORT = {
    "drone": "scrapDrone", "soldier": "forgedSoldier", "sentry": "sentryCore", "dogma": "dogmaFrame",
    "rat": "ratborn", "gunner": "lanternGunner", "brute": "smugglerBrute", "weaver": "nightWeaver",
    "zealot": "zealot", "acolyte": "radiantAcolyte", "guard": "solarGuard", "disciple": "haloDisciple",
    "standin": "standIn", "crawler": "scaffoldCrawler",
}
L, R = 0.08, 0.92  # just inside either wall

AMBUSHES = {
    # Openings: the lead's first locked room, small, some of them alone.
    "awakening": [(2650, 3340, 0, [[("drone", R), ("drone", L)], [("soldier", R)]])],
    "undercroft": [(2720, 3450, 0, [[("drone", L), ("drone", R)], [("soldier", R), ("drone", L)]])],
    "sun_gauges": [(2790, 3480, 0, [[("drone", L), ("drone", R)], [("soldier", L), ("drone", R)]])],
    "breach": [(2440, 3210, 0, [[("drone", L), ("drone", R)], [("soldier", R), ("soldier", L)]])],
    "repair_bay": [(2640, 3290, 0, [[("drone", L), ("drone", R)], [("soldier", L), ("sentry", R)]])],
    "record_hall": [(2470, 3080, 150, [[("drone", L), ("drone", R)], [("soldier", R), ("drone", L)]])],
    "front_gate": [(2030, 2680, 70, [[("drone", L)], [("soldier", R), ("drone", L)]])],
    # Chapter 1
    "foundry_yard": [(3440, 4270, 0, [[("drone", L), ("drone", R)], [("soldier", L), ("soldier", R)], [("dogma", R), ("drone", L), ("drone", 0.8)]])],
    "machine_hall": [(2760, 3470, 0, [[("soldier", L), ("drone", R)], [("sentry", R), ("drone", L)]]),
                     (4720, 5600, 0, [[("soldier", L), ("soldier", R)], [("dogma", R), ("sentry", L), ("drone", 0.84)]])],
    "lock_works": [(3470, 4280, 0, [[("soldier", L), ("drone", R)], [("sentry", L), ("soldier", R), ("drone", 0.84)]])],
    # Chapter 2
    "ember_market": [(1560, 2440, 0, [[("rat", L), ("rat", R)], [("rat", L), ("rat", 0.14), ("gunner", R)], [("brute", R), ("rat", L), ("rat", 0.16)]]),
                     (2780, 3660, 0, [[("rat", L), ("rat", R), ("gunner", 0.85)], [("brute", R), ("brute", L)], [("weaver", R), ("gunner", L), ("rat", 0.8), ("rat", 0.16)]])],
    # Ends well short of the checkpoint (2950: touched from inside, it would skip the fight) and the first timed lamp.
    "toll_canal": [(2270, 2880, 0, [[("rat", L), ("rat", R), ("rat", 0.86)], [("brute", R), ("gunner", L), ("rat", 0.16)], [("weaver", L), ("brute", R), ("gunner", 0.84)]])],
    "lantern_roofs": [(1720, 2480, 150, [[("rat", L), ("rat", R)], [("weaver", R), ("rat", L), ("rat", 0.16)], [("brute", L), ("gunner", R)]]),
                      (3820, 4390, 0, [[("gunner", L), ("rat", R), ("rat", 0.84)], [("weaver", L), ("rat", R), ("gunner", 0.8)], [("brute", R), ("brute", L)]])],
    "cinder_docks": [(1700, 2390, 0, [[("rat", L), ("rat", R)], [("brute", L), ("gunner", R)]]),
                     (4240, 5060, 0, [[("rat", L), ("rat", R), ("gunner", 0.85)], [("weaver", R), ("rat", L), ("rat", 0.15)], [("brute", L), ("brute", R)]])],
    # Chapter 3
    "pilgrim_road": [(1740, 2580, 0, [[("zealot", L), ("zealot", R)], [("guard", R), ("acolyte", L), ("zealot", 0.16)]]),
                     (3140, 3880, 0, [[("zealot", L), ("zealot", 0.16), ("acolyte", R)], [("zealot", L), ("zealot", R), ("disciple", 0.8)], [("guard", L), ("guard", R), ("acolyte", 0.85)]])],
    "bell_tower": [(1262, 1800, 0, [[("zealot", L), ("zealot", R)], [("disciple", R), ("zealot", L), ("acolyte", 0.84)]])],
    "sun_cloister": [(1650, 2490, 0, [[("disciple", L), ("zealot", R), ("zealot", 0.84)], [("guard", L), ("acolyte", R), ("zealot", 0.16)]]),
                     (3150, 3960, 0, [[("zealot", L), ("zealot", R), ("disciple", 0.85)], [("guard", L), ("guard", R), ("acolyte", 0.85)], [("disciple", L), ("disciple", R), ("zealot", 0.16), ("zealot", 0.84)]])],
    "choir_stair": [(1640, 2500, 210, [[("zealot", L), ("zealot", R)], [("guard", R), ("disciple", L), ("acolyte", 0.85)]]),
                    (4330, 5220, 350, [[("zealot", L), ("zealot", R), ("acolyte", 0.86)], [("disciple", L), ("disciple", R), ("zealot", 0.2)], [("guard", L), ("guard", R), ("acolyte", 0.85)]])],
    # Chapter 4
    "eclipse_approach": [(2020, 2690, 0, [[("drone", L), ("drone", R)], [("soldier", L), ("crawler", 0.7), ("crawler", 0.4)]]),
                         (4900, 5480, 0, [[("crawler", 0.25), ("crawler", 0.7), ("drone", R)], [("soldier", R), ("soldier", L), ("crawler", 0.5)], [("dogma", R), ("crawler", 0.3), ("sentry", L)]])],
    "scaffold_ways": [(1510, 2090, 350, [[("crawler", 0.3), ("crawler", 0.7)], [("soldier", R), ("crawler", 0.3)]]),
                      (4540, 5380, 910, [[("crawler", 0.2), ("crawler", 0.8)], [("soldier", L), ("soldier", R)], [("crawler", 0.2), ("crawler", 0.5), ("crawler", 0.8), ("sentry", R)]])],
    "still_quarter": [(2740, 3440, 0, [[("standin", L), ("standin", R)], [("soldier", R), ("standin", L), ("standin", 0.16)]]),
                      (4660, 5140, 0, [[("standin", L), ("standin", R)], [("standin", L), ("standin", R), ("standin", 0.75)], [("standin", L), ("standin", 0.2), ("standin", R), ("soldier", 0.8)]])],
    "corona_stair": [(4230, 5080, 1190, [[("standin", L), ("standin", R), ("crawler", 0.75)], [("soldier", L), ("soldier", R), ("crawler", 0.5)], [("dogma", R), ("standin", L), ("standin", 0.8), ("crawler", 0.3), ("crawler", 0.6)]])],
}


def at(kind, x, y):
    return {"kind": SHORT.get(kind, kind), "pos": {"x": float(x), "y": float(y)}}


# Whole enemy lists for levels whose Foundry guards stood in for the machines that belong there (DEC-019).
ENEMIES = {
    "scaffold_ways": [at("drone", 400, 0), at("crawler", 640, 230), at("drone", 1150, 0), at("soldier", 1950, 350),
                      at("sentry", 2850, 560), at("soldier", 3850, 700), at("crawler", 4700, 1150), at("drone", 5000, 910),
                      at("soldier", 5200, 910)],
    "still_quarter": [at("standin", 420, 0), at("standin", 640, 0), at("standin", 760, 0), at("soldier", 1400, 0),
                      at("standin", 2950, 0), at("standin", 3060, 0), at("sentry", 4050, 0), at("standin", 4850, 0)],
    "corona_stair": [at("drone", 400, 0), at("crawler", 540, 230), at("drone", 1100, 0), at("sentry", 2500, 630),
                     at("soldier", 3500, 0), at("drone", 4600, 1190), at("soldier", 4800, 1190)],
}

SCENES = {
    "foundry_yard": [{"cue": "start", "scene": "yard.arrive"}],
    # Among the Stand-ins, once they are on screen, not at the door.
    "still_quarter": [{"cue": {"case": "reach", "_0": 330.0}, "scene": "still.arrive"},
                      # With the first street of them behind.
                      {"cue": {"case": "reach", "_0": 1000.0}, "scene": "still.shapes"}],
}

JOINS = {"masons_span": {"scrapDrone": "scaffoldCrawler"}}


def main():
    levels = json.load(open(os.path.join(ROOT, "data/index.json")))["levels"]
    out = os.path.join(ROOT, "data/play")
    os.makedirs(out, exist_ok=True)
    for id_ in levels:
        base = json.load(open(os.path.join(ROOT, f"data/levels/{id_}.json")))
        d = {}
        if id_ in AMBUSHES:
            d["ambushes"] = [{"x0": float(a), "x1": float(b), "y": float(y),
                              "waves": [[[SHORT[k], x] for k, x in w] for w in waves]} for a, b, y, waves in AMBUSHES[id_]]
        if id_ in ENEMIES:
            # Heights come from the level itself where a guard already stood there.
            by_x = {e["pos"]["x"]: e["pos"]["y"] for e in base["enemies"]}
            for e in ENEMIES[id_]:
                e["pos"]["y"] = by_x.get(e["pos"]["x"], e["pos"]["y"])
            d["enemies"] = ENEMIES[id_]
        if id_ in SCENES:
            d["scenes"] = SCENES[id_]
        if id_ in JOINS:
            d["joins"] = JOINS[id_]
        if d:
            with open(os.path.join(out, f"{id_}.json"), "w") as f:
                json.dump(d, f, indent=1)
                f.write("\n")
    print(f"play layers: {len(os.listdir(out))}")


if __name__ == "__main__":
    main()
