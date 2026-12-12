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
	check(Array(sp["machines"]) == ["scrapDrone", "forgedSoldier", "sentryCore", "dogmaFrame"], "the machines")
	check(Fighter.team_of("elyra") == "hero", "she is a hero")
	check(GameScene.route_lead("elyra") == "caelen", "she plays Caelen's route")
	check(GameScene.route("elyra") == GameScene.route("caelen"), "the same levels")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check(not (c.route as Dictionary).has("elyra"), "no story route of hers in %s" % c.id)
	check(not index.factions.any(func(f: Dictionary) -> bool: return f.lead == "elyra"), "she leads no faction yet")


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
