extends SceneTree
## Elyra's kit (docs/superpowers/specs/2026-12-10-elyra-kit-design.md).
##   godot --headless --path . -s res://tests/test_elyra.gd

const P1 := preload("res://tests/test_progression.gd")

var _checks := 0
var _bad := 0
var t: Tuning


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_bad += 1
		print("FAIL ", what)


func _init() -> void:
	t = Tuning.load_default()
	_body()
	_rewire_start()
	_rewire_clock()
	_sides()
	_jolt()
	_counts()
	_track()
	_tether()
	_relay()
	_overclock()
	_wants()
	_bots()
	_repair_bay()
	print("elyra: %d checks, %d failed" % [_checks, _bad])
	quit(1 if _bad > 0 else 0)


func _body() -> void:
	var e := t.spec("elyra")
	check(e != null, "she has a spec")
	if e == null:
		return
	check(e.max_hp == 90.0 and e.width == 34.0 and e.height == 84.0, "health and size")
	check(e.run_speed == 265.0 and e.jump_speed == 670.0, "run and jump")
	check([e.dodge.duration, e.dodge.speed, e.dodge.invulnerable.lower, e.dodge.invulnerable.upper,
		e.dodge.cooldown] == [16, 540.0, 1, 10, 26], "dodge")
	check(e.parry_window == 6 and e.attacks.size() == 2, "parry window and two swings")
	var a: Specs.AttackSpec = e.attacks[0]
	var b: Specs.AttackSpec = e.attacks[1]
	check([a.windup, a.active, a.recovery, a.damage, a.reach] == [3, 4, 12, 9.0, 70.0], "the jab")
	check([b.windup, b.active, b.recovery, b.damage, b.reach] == [6, 4, 18, 15.0, 110.0], "the arc")
	var sp := e.special
	check(String(sp["case"]) == "rewire" and int(sp["cooldown"]) == 720 and float(sp["reach"]) == 280.0
		and int(sp["turnFrames"]) == 240 and int(sp["joltFrames"]) == 180, "Rewire")
	check(Array(sp["machines"]) == ["scrapDrone", "forgedSoldier", "sentryCore", "dogmaFrame", "standIn", "scaffoldCrawler"], "the machines")
	check(Fighter.team_of("elyra") == "hero", "she is a hero")
	# Her story (DEC-029): her own opening, then Caelen's levels; no longer a preview.
	var mine := GameScene.route("elyra")
	check(mine[0] == "repair_bay", "she opens at the Repair Bay")
	check(mine.slice(1) == GameScene.route("caelen").slice(1), "then plays the Foundry route")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check((c.route as Dictionary).has("elyra"), "she has a route in %s" % c.id)
	check(index.factions.any(func(f: Dictionary) -> bool: return f.id == "foundry" and f.lead == "elyra" and f.opening == "repair_bay"),
		"she is a Foundry lead, opening at the Repair Bay")
	check(not GameScene.PREVIEW_LEADS.has("elyra"), "she is no longer a preview lead")


## Her opening teaches Rewire: only machines, two of them in reach of each other before Orion joins, and the bot, at her
## real health, turns one of those before he does and reaches the gate.
func _repair_bay() -> void:
	var lv := Level.load_id("repair_bay")
	var machines: Array = t.elyra.special["machines"]
	var reach := float(t.elyra.special["reach"])
	var alone: Array = lv.enemies.filter(func(e: Level.Placement) -> bool: return e.pos.x < lv.partner.pos.x)
	check(lv.enemies.all(func(e: Level.Placement) -> bool: return e.kind in machines), "every enemy there can be turned")
	check(alone.size() >= 2 and absf(alone[0].pos.x - alone[1].pos.x) < reach, "the first two stand within Rewire's reach")
	for seed in [1, 2, 3]:
		var w := World.from_level(lv, "elyra", t, seed, -1, {}, {"elyra": 0, "orion": 0})
		var pilot := Autopilot.new(true)
		var turned := false
		var joined := false
		var early := false
		var downs := 0
		for i in 60 * 120:
			if w.is_over:
				break
			for e: Dictionary in w.step(pilot.input_for(w)):
				turned = turned or e.case == "rewired"
				if e.case == "joined":
					joined = true
					early = turned
		var hp := 0.0
		for f: Fighter in w.fighters:
			if f.kind == "elyra":
				hp = f.hp
		print("repair bay, seed %d: complete %s in %.0f s, she ends on %.0f of %.0f" % [seed, w.is_complete, w.frame / 60.0, hp, t.elyra.max_hp])
		check(w.is_complete, "she gets through the Repair Bay, seed %d" % seed)
		check(joined and early, "and turns a machine before Orion joins, seed %d" % seed)


## Elyra (controlled, facing right at x 400) and Orion in an arena, the enemies asleep and idle.
func _arena(enemies: Array = [], step := 0) -> World:
	var w := World.from_level(P1.arena(enemies, true), "elyra", t, 1, -1, {}, {"elyra": step, "orion": step})
	var me := w.controlled()
	me.pos.x = 400.0
	me.facing = 1.0
	me.on_ground = true
	for f: Fighter in w.fighters:
		if f.kind == "orion":
			f.pos.x = 320.0
			f.ai_cooldown = 100000
		if f.team == "enemy":
			f.awake = false
			f.ai_cooldown = 100000
	return w


static func _kind(w: World, kind: String) -> Fighter:
	for f: Fighter in w.fighters:
		if f.kind == kind:
			return f
	return null


static func _special() -> InputFrame:
	return InputFrame.make(0.0, false, false, false, false, true)


static func _has(ev: Array, case_name: String) -> bool:
	return ev.any(func(e: Dictionary) -> bool: return e.case == case_name)


static func _count(ev: Array, case_name: String) -> int:
	return ev.filter(func(e: Dictionary) -> bool: return e.case == case_name).size()


## A boss winding up its first swing.
static func _winding(f: Fighter) -> void:
	f.enter_attack(0)


func _rewire_start() -> void:
	# A machine in reach is turned, and the cooldown is spent.
	var w := _arena([["forgedSoldier", 520]])
	var ev := w.step(_special())
	var s := _kind(w, "forgedSoldier")
	check(s.turned_frames == 240 and s.turned_by == w.controlled().id, "a machine is turned for 240 frames")
	check(w.controlled().special_cooldown == 720, "turning spends the 12 s cooldown")
	check(_has(ev, "rewired") and s.team == "enemy", "an event, and its team stays enemy")

	# A person is jolted.
	w = _arena([["zealot", 520]])
	ev = w.step(_special())
	var z := _kind(w, "zealot")
	check(z.jolted_frames == 180 and z.turned_frames == 0 and _has(ev, "jolted"), "a person is jolted for 180 frames")
	check(w.controlled().special_cooldown == 720, "a jolt spends the cooldown")

	# A boss winding up, with nothing else in reach: its attack is cancelled.
	w = _arena([["lineWarden", 520]])
	_winding(_kind(w, "lineWarden"))
	ev = w.step(_special())
	var b := _kind(w, "lineWarden")
	check(b.state != Fighter.St.ATTACK and _has(ev, "cancelled"), "a boss winding up has its attack cancelled")
	check(b.turned_frames == 0 and b.jolted_frames == 0, "a boss is never turned or jolted")
	check(w.controlled().special_cooldown == 720, "a cancel spends the cooldown")

	# An idle boss: nothing, and nothing spent.
	w = _arena([["lineWarden", 520]])
	ev = w.step(_special())
	check(not _has(ev, "cancelled") and w.controlled().special_cooldown == 0, "an idle boss costs nothing")

	# A boss already striking is not winding up.
	w = _arena([["lineWarden", 520]])
	b = _kind(w, "lineWarden")
	_winding(b)
	b.state_frame = b.current_attack().windup + 1
	w.step(_special())
	check(w.controlled().special_cooldown == 0, "a boss already striking costs nothing")

	# A non-boss enemy beats a nearer boss winding up.
	w = _arena([["lineWarden", 470], ["scrapDrone", 640]])
	_winding(_kind(w, "lineWarden"))
	w.step(_special())
	check(_kind(w, "scrapDrone").turned_frames == 240, "a non-boss enemy beats a nearer boss")
	check(_kind(w, "lineWarden").state == Fighter.St.ATTACK, "and the boss keeps its swing")

	# In front beats nearer behind.
	w = _arena([["scrapDrone", 350], ["forgedSoldier", 620]])
	w.step(_special())
	check(_kind(w, "forgedSoldier").turned_frames == 240 and _kind(w, "scrapDrone").turned_frames == 0,
		"one in front beats a nearer one behind")
	# Behind, when no one is in front.
	w = _arena([["scrapDrone", 250]])
	w.step(_special())
	check(_kind(w, "scrapDrone").turned_frames == 240, "one behind when no one is in front")

	# Out of reach: nothing, nothing spent.
	w = _arena([["forgedSoldier", 700]])
	w.step(_special())
	check(_kind(w, "forgedSoldier").turned_frames == 0 and w.controlled().special_cooldown == 0, "out of reach costs nothing")

	# On cooldown: nothing.
	w = _arena([["forgedSoldier", 520]])
	w.controlled().special_cooldown = 30
	w.step(_special())
	check(_kind(w, "forgedSoldier").turned_frames == 0, "nothing on cooldown")

	# Mid-dodge: nothing while the dodge lasts.
	w = _arena([["forgedSoldier", 560]])
	w.step(InputFrame.make(0.0, false, false, false, true))
	w.step(_special())
	check(w.controlled().state == Fighter.St.DODGE and _kind(w, "forgedSoldier").turned_frames == 0, "nothing during a dodge")

	# In the air: it works.
	w = _arena([["forgedSoldier", 520]])
	w.controlled().on_ground = false
	w.controlled().pos.y = 60.0
	w.controlled().state = Fighter.St.AIR
	w.step(_special())
	check(_kind(w, "forgedSoldier").turned_frames == 240, "it works in the air")


func _rewire_clock() -> void:
	var w := _arena([["forgedSoldier", 520]])
	var ev := w.step(_special())
	var n := 0
	for i in 240:
		n += _count(w.step(InputFrame.neutral()), "unrewired")
	var s := _kind(w, "forgedSoldier")
	check(s.turned_frames == 0 and s.turned_by == -1 and n == 1, "it goes back after 240 frames, once")

	w = _arena([["zealot", 520]])
	w.step(_special())
	for i in 180:
		w.step(InputFrame.neutral())
	check(_kind(w, "zealot").jolted_frames == 0, "a jolt wears off after 180 frames")

	# Her death ends it; a hit on the machine does not.
	w = _arena([["forgedSoldier", 520]])
	w.step(_special())
	_kind(w, "forgedSoldier").hp -= 10.0
	w.step(InputFrame.neutral())
	check(_kind(w, "forgedSoldier").turned_frames > 0, "a hit on the turned machine does not end it")
	w.controlled().hp = 0.0
	w.controlled().enter(Fighter.St.DEAD)
	ev = w.step(InputFrame.neutral())
	check(_kind(w, "forgedSoldier").turned_frames == 0 and _has(ev, "unrewired"), "her death ends it")



## An arena where the named enemies are awake and free to act.
func _live(enemies: Array) -> World:
	var w := _arena(enemies)
	for f: Fighter in w.fighters:
		if f.team == "enemy":
			f.awake = true
			f.ai_cooldown = 0
	return w


## Runs `frames` neutral frames; returns every event.
static func _run(w: World, frames: int) -> Array:
	var all: Array = []
	for i in frames:
		all.append_array(w.step(InputFrame.neutral()))
	return all


static func _hits_on(ev: Array, by: int, target: int) -> int:
	return ev.filter(func(e: Dictionary) -> bool:
		return e.case == "hit" and int(e.get("attacker", -1)) == by and int(e.get("target", -1)) == target).size()


## World.step replaces every fighter with a copy: fetch again after each step.
func _sides() -> void:
	var w := _arena([["forgedSoldier", 520], ["scrapDrone", 900]])
	check(w.opposed(w.controlled(), _kind(w, "forgedSoldier")) and not w.opposed(_kind(w, "forgedSoldier"), _kind(w, "scrapDrone"))
		and not w.opposed(w.controlled(), _kind(w, "orion")), "untouched, sides are teams")
	w.step(_special())
	var s := _kind(w, "forgedSoldier")
	check(not w.opposed(w.controlled(), s) and w.opposed(s, _kind(w, "scrapDrone")) and not w.opposed(s, _kind(w, "orion")),
		"turned, it changes sides")

	# A turned soldier walks to the nearest enemy and hurts it, at the swing's own damage.
	w = _live([["forgedSoldier", 470], ["zealot", 760]])
	_kind(w, "zealot").ai_cooldown = 100000
	# Not already swinging at her when she turns it: that swing would stay theirs.
	_kind(w, "forgedSoldier").ai_cooldown = 100000
	w.step(_special())
	_kind(w, "forgedSoldier").ai_cooldown = 0
	var zid := _kind(w, "zealot").id
	var sid := _kind(w, "forgedSoldier").id
	var hp0 := _kind(w, "zealot").hp
	var ev := _run(w, 200)
	check(_kind(w, "zealot").hp < hp0, "a turned soldier hurts an enemy")
	var hit: Array = ev.filter(func(e: Dictionary) -> bool: return e.case == "hit" and int(e.attacker) == sid and int(e.target) == zid)
	check(not hit.is_empty() and float(hit[0].damage) == t.spec("forgedSoldier").attacks[0].damage, "at the swing's own damage")
	check(w.controlled().hp == w.controlled().spec.max_hp and _kind(w, "orion").hp == _kind(w, "orion").spec.max_hp,
		"and never hurts a hero")

	# Heroes' hits pass through it.
	w = _arena([["forgedSoldier", 450]])
	w.step(_special())
	hp0 = _kind(w, "forgedSoldier").hp
	for i in 30:
		w.step(InputFrame.make(0.0, false, false, i % 10 == 0))
	check(_kind(w, "forgedSoldier").hp == hp0, "her swings pass through a turned machine")

	# An AI Orion leaves it alone; another enemy goes for it.
	w = _live([["scrapDrone", 330], ["forgedSoldier", 290]])
	w.controlled().facing = -1.0
	_kind(w, "orion").pos.x = 600.0
	_kind(w, "orion").ai_cooldown = 0
	w.step(_special())
	var did := _kind(w, "scrapDrone").id
	check(_kind(w, "scrapDrone").turned_frames == 240, "the drone is turned")
	var hp_d := _kind(w, "scrapDrone").hp
	ev = _run(w, 240)
	check(_hits_on(ev, _kind(w, "orion").id, did) == 0, "Orion never hits a turned machine")
	check(w.fighter(did) == null or not w.fighter(did).is_alive() or w.fighter(did).hp < hp_d, "another enemy fights it")

	# A turned Dogma Frame wards no enemy and no hero; untouched, it wards the soldier.
	w = _arena([["dogmaFrame", 470], ["forgedSoldier", 560]])
	_kind(w, "dogmaFrame").awake = true
	check(w.is_warded(_kind(w, "forgedSoldier").id), "the frame wards a soldier")
	w.step(_special())
	check(_kind(w, "dogmaFrame").turned_frames == 240 and not w.is_warded(_kind(w, "forgedSoldier").id)
		and not w.is_warded(w.controlled().id), "turned, it wards no one")

	# It goes back at 240 frames and fights the heroes again.
	w = _arena([["forgedSoldier", 520], ["scrapDrone", 900]])
	w.step(_special())
	_run(w, 240)
	check(w.opposed(w.controlled(), _kind(w, "forgedSoldier")), "back on its side")

	# A swing started while turned finishes against enemies; one started before the turn, against heroes.
	w = _arena([["forgedSoldier", 520], ["scrapDrone", 900]])
	w.step(_special())
	_kind(w, "forgedSoldier").enter_attack(0)
	_kind(w, "forgedSoldier").turned_frames = 2
	_run(w, 3)
	s = _kind(w, "forgedSoldier")
	check(s.turned_frames == 0 and s.state == Fighter.St.ATTACK and not w.opposed(s, w.controlled()),
		"a swing started turned stays on her side")
	w = _arena([["forgedSoldier", 520]])
	_kind(w, "forgedSoldier").enter_attack(0)
	w.step(_special())
	s = _kind(w, "forgedSoldier")
	check(s.turned_frames == 240 and s.state == Fighter.St.ATTACK and w.opposed(s, w.controlled()),
		"a swing started before the turn stays theirs")

	# A lit turned drone's blast hurts enemies only.
	w = _arena([["scrapDrone", 440], ["forgedSoldier", 480]])
	w.step(_special())
	did = _kind(w, "scrapDrone").id
	w.fighter(did).enter(Fighter.St.FUSE)
	hp0 = _kind(w, "forgedSoldier").hp
	_run(w, 70)
	check((w.fighter(did) == null or not w.fighter(did).is_alive()) and _kind(w, "forgedSoldier").hp < hp0, "a turned drone's blast hurts an enemy")
	check(w.controlled().hp == w.controlled().spec.max_hp, "and not her")


func _jolt() -> void:
	var w := _live([["zealot", 460]])
	w.step(_special())
	var zid := _kind(w, "zealot").id
	var started := 0
	for i in 170:
		for e: Dictionary in w.step(InputFrame.neutral()):
			if e.case == "swing" and int(e.id) == zid:
				started += 1
	check(started == 0 and w.fighter(zid).jolted_frames > 0, "a jolted enemy starts no attack")
	check(w.fighter(zid).team == "enemy" and w.opposed(w.fighter(zid), w.controlled()), "and stays on its side")
	# Its clock, like every clock, stands still in hit-stop.
	_run(w, 60)
	check(w.fighter(zid).jolted_frames == 0, "the jolt wears off")
	# A swing already started finishes.
	w = _arena([["zealot", 460]])
	_kind(w, "zealot").enter_attack(0)
	w.step(_special())
	var z := _kind(w, "zealot")
	check(z.jolted_frames == 180 and z.state == Fighter.St.ATTACK, "a swing already started goes on")


func _counts() -> void:
	var w := _arena([["forgedSoldier", 520]])
	w.step(_special())
	check(w.enemies_left() == 1, "a turned machine still counts as an enemy")
	# A boss's help turned still counts as its help.
	w = _arena([["lineWarden", 900], ["forgedSoldier", 520]])
	w.step(_special())
	var b := _kind(w, "lineWarden")
	var allies: Array = w.fighters.filter(func(f: Fighter) -> bool: return f.team == b.team and f.is_alive() and f.id != b.id)
	check(allies.size() == 1 and (allies[0] as Fighter).turned_frames == 240, "the Warden still counts it as help")


func _track() -> void:
	var p := Progression.load_default()
	check(p.abilities("elyra").map(func(a: Dictionary) -> String: return String(a.id)) == ["tether", "relay", "overclock"],
		"her track")
	check(p.abilities("elyra").map(func(a: Dictionary) -> String: return String(a.name)) == ["Tether", "Rewire: Relay", "Overclock"],
		"the approved names")
	check(p.abilities("elyra").map(func(a: Dictionary) -> String: return String(a.card)) == [
		"A last swing ends your chain and pulls what it hits to you.",
		"Your rewire takes a second enemy nearby.",
		"Special while a machine is turned: it fights twice as hard, then burns out."], "the approved card text")
	var s := p.slot("elyra", "tether")
	check(s != null and s.reach == 180.0 and s.damage == 12.0 and float(s.effect.get("pull", 0.0)) == 10.0, "Tether's line")


## Elyra presses attack every frame until her chain's last swing starts (or `frames` pass), then lets go; returns the events.
static func _chain(w: World, frames := 60) -> Array:
	var all: Array = []
	var pressing := true
	for i in frames:
		var ev := w.step(InputFrame.make(0.0, false, false, pressing))
		all.append_array(ev)
		if ev.any(func(e: Dictionary) -> bool: return e.case == "swing" and (int(e.index) == 1 and e.has("slot") or e.get("slot", "") == "tether")):
			pressing = false
	return all


## Elyra on a floor that ends at `edge`, another from `far` on; `enemies` as in the arena.
func _ledge(edge: float, far: float, enemies: Array, step: int) -> World:
	var placed: Array = []
	for e: Array in enemies:
		placed.append({"kind": e[0], "pos": {"x": float(e[1]), "y": 0.0}})
	var lv := Level.from_data({
		"name": "Ledge test", "width": 2000.0, "start": {"x": 400.0, "y": 0.0},
		"platforms": [P1._plat(-200, edge, 0), P1._plat(far, 2200, 0)],
		"hazards": [], "levers": [], "plates": [], "gates": [], "checkpoints": [], "pickups": [], "enemies": placed,
		"partner": null, "boss": null, "twin": null, "scenes": [], "exitX": 1900.0, "killY": -260.0})
	var w := World.from_level(lv, "elyra", t, 1, -1, {}, {"elyra": step})
	w.controlled().pos.x = 400.0
	w.controlled().facing = 1.0
	for f: Fighter in w.fighters:
		if f.team == "enemy":
			f.awake = false
			f.ai_cooldown = 100000
	return w


func _tether() -> void:
	var w := _arena([["scrapDrone", 560]], 1)
	var ev: Array = []
	for i in 60:
		ev.append_array(w.step(InputFrame.make(0.0, false, false, not _has(ev, "pulled"))))
		if _has(ev, "pulled"):
			break
	var d := _kind(w, "scrapDrone")
	check(ev.any(func(e: Dictionary) -> bool: return e.case == "swing" and e.get("slot", "") == "tether"), "a third press throws the line")
	check(_has(ev, "pulled") and d.hp < d.spec.max_hp, "it hits and pulls")
	var gap := (d.pos.x - w.controlled().pos.x) * w.controlled().facing
	var want := w.controlled().spec.width / 2.0 + d.spec.width / 2.0 + 10.0
	check(absf(gap - want) < 1.0, "it ends just in front of her (%.1f, want %.1f)" % [gap, want])

	w = _arena([["scrapDrone", 560]], 0)
	ev = _chain(w)
	check(not ev.any(func(e: Dictionary) -> bool: return e.get("slot", "") == "tether") and not _has(ev, "pulled"), "no line before step 1")

	# A boss or a rooted enemy is not moved.
	for kind: String in ["lineWarden", "dummy"]:
		w = _arena([[kind, 560]], 1)
		ev = _chain(w)
		check(not _has(ev, "pulled") and absf(_kind(w, kind).pos.x - 560.0) < 40.0, "%s is not pulled" % kind)

	# Over a gap it stops short, on the enemy's own ground.
	w = _ledge(430.0, 520.0, [["scrapDrone", 560]], 1)
	ev = _chain(w)
	d = _kind(w, "scrapDrone")
	check(d != null and _has(ev, "pulled") and d.pos.x >= 520.0 and d.on_ground and d.is_alive(),
		"over a gap it stops at the edge (x %.0f)" % (d.pos.x if d != null else -1.0))


func _relay() -> void:
	var w := _arena([["forgedSoldier", 520], ["scrapDrone", 650]], 2)
	var ev := w.step(_special())
	check(_kind(w, "forgedSoldier").turned_frames == 240 and _kind(w, "scrapDrone").turned_frames == 240
		and _count(ev, "rewired") == 2, "Relay turns a second machine")
	w = _arena([["forgedSoldier", 520], ["scrapDrone", 650]], 1)
	w.step(_special())
	check(_kind(w, "scrapDrone").turned_frames == 0, "not before step 2")
	w = _arena([["forgedSoldier", 520], ["scrapDrone", 760]], 2)
	w.step(_special())
	check(_kind(w, "scrapDrone").turned_frames == 0, "not past 200 from the first")
	w = _arena([["zealot", 520], ["ratborn", 600]], 2)
	w.step(_special())
	check(_kind(w, "zealot").jolted_frames == 180 and _kind(w, "ratborn").jolted_frames == 180, "it jolts a second person")
	w = _arena([["forgedSoldier", 520], ["lineWarden", 600]], 2)
	_winding(_kind(w, "lineWarden"))
	ev = w.step(_special())
	check(not _has(ev, "cancelled") and _kind(w, "lineWarden").state == Fighter.St.ATTACK, "a boss is never the second")
	w = _arena([["lineWarden", 600], ["scrapDrone", 750]], 2)
	_winding(_kind(w, "lineWarden"))
	ev = w.step(_special())
	check(_has(ev, "cancelled") and _kind(w, "scrapDrone").turned_frames == 0, "a boss cancel takes no second")
	check(w.controlled().special_cooldown == 720, "one cooldown for both")


func _overclock() -> void:
	# Below step 3, a press during a rewire does nothing.
	var w := _arena([["forgedSoldier", 520], ["scrapDrone", 900]], 2)
	w.step(_special())
	_run(w, 30)
	var ev := w.step(_special())
	check(not _has(ev, "overclocked") and _kind(w, "forgedSoldier").turned_frames > 0, "no Overclock before step 3")

	# At step 3: every machine she turned, 90 frames of double damage and no gap, then it burns out, once.
	w = _arena([["forgedSoldier", 520], ["scrapDrone", 620], ["zealot", 1000]], 3)
	w.step(_special())
	var sid := _kind(w, "forgedSoldier").id
	var did := _kind(w, "scrapDrone").id
	_run(w, 30)
	ev = w.step(_special())
	check(_count(ev, "overclocked") == 2, "both turned machines are overclocked")
	check(w.fighter(sid).overclock_frames == 90 and w.controlled().special_cooldown == 720, "90 frames, and the cooldown starts over")
	w.fighter(sid).ai_cooldown = 500
	w.step(InputFrame.neutral())
	check(w.fighter(sid).ai_cooldown == 0, "no gap between its attacks")
	var all := _run(w, 95)
	check(_count(all, "burnedOut") == 2 and not w.fighter(sid).is_alive(), "then they burn out, once each")
	check(_count(all, "unrewired") == 0, "burning out is not going back")

	# Double damage (the zealot out of Relay's reach, so it is neither jolted nor staggered).
	w = _arena([["forgedSoldier", 470], ["zealot", 700]], 3)
	_kind(w, "forgedSoldier").ai_cooldown = 100000
	w.step(_special())
	sid = _kind(w, "forgedSoldier").id
	_kind(w, "zealot").ai_cooldown = 100000
	w.step(_special())
	w.fighter(sid).ai_cooldown = 0
	all = _run(w, 90)
	var hits: Array = all.filter(func(e: Dictionary) -> bool: return e.case == "hit" and int(e.attacker) == sid)
	check(not hits.is_empty() and float(hits[0].damage) == 2.0 * t.spec("forgedSoldier").attacks[0].damage, "double damage")

	# A machine that died before the press is skipped.
	w = _arena([["forgedSoldier", 520], ["scrapDrone", 620]], 3)
	w.step(_special())
	did = _kind(w, "scrapDrone").id
	w.fighter(did).hp = 0.0
	w.fighter(did).enter(Fighter.St.DEAD)
	_run(w, 2)
	ev = w.step(_special())
	check(_count(ev, "overclocked") == 1, "a dead one is skipped")

	# On a jolted person: a second shock, 10 damage and 60 frames of stagger, once.
	w = _arena([["zealot", 520]], 3)
	w.step(_special())
	var zid := _kind(w, "zealot").id
	var hp0 := w.fighter(zid).hp
	_run(w, 20)
	ev = w.step(_special())
	check(w.fighter(zid).hp == hp0 - 10.0 and w.fighter(zid).state == Fighter.St.STAGGERED, "a jolted person backfires")
	_run(w, 2)
	ev = w.step(_special())
	check(not _has(ev, "overclocked") and w.fighter(zid).hp == hp0 - 10.0, "once")

	# Nothing turned or jolted: the press is a plain Rewire, or nothing on cooldown.
	w = _arena([["forgedSoldier", 900]], 3)
	w.controlled().special_cooldown = 100
	ev = w.step(_special())
	check(not _has(ev, "overclocked") and w.controlled().special_cooldown < 100, "nothing to overclock: nothing")


## Awake enemies, idle.
func _awake(enemies: Array, step := 0) -> World:
	var w := _arena(enemies, step)
	for f: Fighter in w.fighters:
		if f.team == "enemy":
			f.awake = true
	return w


func _wants() -> void:
	var w := _awake([["forgedSoldier", 900], ["scrapDrone", 1000]])
	check(not w.rewire_wanted(w.controlled()), "nothing near her: no")
	w = _awake([["forgedSoldier", 520], ["scrapDrone", 700]])
	check(w.rewire_wanted(w.controlled()), "a machine in reach and two enemies near: yes")
	w = _awake([["forgedSoldier", 520]])
	check(not w.rewire_wanted(w.controlled()), "a lone machine: no")
	w = _awake([["zealot", 520], ["ratborn", 650]])
	check(w.rewire_wanted(w.controlled()), "a person in reach and two near: yes (a jolt)")
	w = _awake([["forgedSoldier", 520], ["scrapDrone", 700]])
	w.controlled().special_cooldown = 5
	check(not w.rewire_wanted(w.controlled()), "on cooldown: no")
	w = _awake([["dummy", 520], ["dummy", 600]])
	check(not w.rewire_wanted(w.controlled()), "training dummies: no")
	w = _awake([["lineWarden", 560]])
	check(not w.rewire_wanted(w.controlled()), "an idle boss: no")
	_winding(_kind(w, "lineWarden"))
	check(w.rewire_wanted(w.controlled()), "a boss winding up in reach: yes")

	# Overclock: a turned machine fighting, under 120 frames left.
	# The drone starts out of Relay's reach, then comes close.
	w = _awake([["forgedSoldier", 520], ["scrapDrone", 900]], 3)
	w.step(_special())
	_kind(w, "scrapDrone").pos.x = 640.0
	var s := _kind(w, "forgedSoldier")
	check(not w.overclock_wanted(w.controlled()), "fresh turn: not yet")
	s.turned_frames = 100
	check(w.overclock_wanted(w.controlled()), "under 2 s left, enemies near it: yes")
	w = _awake([["forgedSoldier", 520], ["scrapDrone", 620]], 2)
	w.step(_special())
	_kind(w, "forgedSoldier").turned_frames = 100
	check(not w.overclock_wanted(w.controlled()), "below step 3: no")


func _bots() -> void:
	# The autopilot rewires into a crowd of machines.
	var w := _awake([["forgedSoldier", 560], ["scrapDrone", 700], ["scrapDrone", 760]])
	var pilot := Autopilot.new(true)
	var turned := false
	for i in 120:
		for e: Dictionary in w.step(pilot.input_for(w)):
			turned = turned or e.case == "rewired"
	check(turned, "the autopilot rewires")
	# Elyra run by the AI (the player on Orion) does too.
	w = _awake([["forgedSoldier", 560], ["scrapDrone", 700], ["scrapDrone", 760]])
	var orion := _kind(w, "orion")
	w.controlled_id = orion.id
	turned = false
	for i in 120:
		for e: Dictionary in w.step(InputFrame.neutral()):
			turned = turned or (e.case == "rewired" and int(e.by) == _kind(w, "elyra").id)
	check(turned, "an AI-run Elyra rewires")
	# The autopilot never swings at a machine she turned: it fights beside her.
	w = _awake([["scrapDrone", 460]])
	var drone := _kind(w, "scrapDrone")
	drone.turned_frames = 200
	drone.turned_by = w.controlled().id
	drone.ai_cooldown = 100000
	pilot = Autopilot.new(true)
	var swung := false
	for i in 60:
		var inp := pilot.input_for(w)
		swung = swung or inp.attack
		w.step(inp)
		_kind(w, "scrapDrone").ai_cooldown = 100000
	check(not swung, "the autopilot leaves her turned machine alone")
