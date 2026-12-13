extends SceneTree
## Lira's kit (docs/superpowers/specs/2026-12-13-lira-kit-design.md).
##   godot --headless --path . -s res://tests/test_lira.gd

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
	_reading()
	_lost()
	_guarded()
	_lift()
	_harder()
	_faster()
	print("lira: %d checks, %d failed" % [_checks, _bad])
	quit(1 if _bad > 0 else 0)


func _body() -> void:
	var e := t.spec("lira")
	check(e != null, "she has a spec")
	if e == null:
		return
	check(e.max_hp == 90.0 and e.width == 34.0 and e.height == 84.0, "health and size")
	check(e.run_speed == 258.0 and e.jump_speed == 660.0, "run and jump")
	check([e.dodge.duration, e.dodge.speed, e.dodge.invulnerable.lower, e.dodge.invulnerable.upper,
		e.dodge.cooldown] == [16, 540.0, 1, 10, 26], "dodge")
	check(e.parry_window == 6 and e.attacks.size() == 2, "parry window and two swings")
	var a: Specs.AttackSpec = e.attacks[0]
	var b: Specs.AttackSpec = e.attacks[1]
	check([a.windup, a.active, a.recovery, a.damage, a.reach] == [5, 4, 16, 12.0, 84.0], "the thrust")
	check([b.windup, b.active, b.recovery, b.damage, b.reach] == [8, 5, 22, 19.0, 96.0], "the overhead")
	var sp := e.special
	check(String(sp["case"]) == "recite" and int(sp["cooldown"]) == 720 and int(sp["lostCooldown"]) == 180
		and int(sp["frames"]) == 60 and int(sp["liftFrames"]) == 360 and float(sp["damageScale"]) == 1.3
		and int(sp["recoveryCut"]) == 3, "Recite")
	check(Fighter.team_of("lira") == "hero", "she is a hero")
	# Her kit comes before her story: she borrows Seraphine's route and is in no menu.
	check(GameScene.route_lead("lira") == "seraphine", "she plays Seraphine's route")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check(not (c.route as Dictionary).has("lira"), "she has no route of her own in %s yet" % c.id)
	check(not index.factions.any(func(f: Dictionary) -> bool: return f.lead == "lira"), "nor a place in the menus")


## Lira (controlled, facing right at x 400) and Orion in an arena, with a training dummy awake at `foe_x`: it never
## moves or swings, so nothing happens that a test did not do.
func _arena(step := 0, foe_x := 800.0) -> World:
	var w := World.from_level(P1.arena([["dummy", foe_x]], true), "lira", t, 1, -1, {}, {"lira": step, "orion": step})
	var me := w.controlled()
	me.pos.x = 400.0
	me.facing = 1.0
	me.on_ground = true
	for f: Fighter in w.fighters:
		f.awake = true
		f.ai_cooldown = 100000
		if f.kind == "orion":
			f.pos.x = 320.0
	return w


static func _kind(w: World, kind: String) -> Fighter:
	for f: Fighter in w.fighters:
		if f.kind == kind:
			return f
	return null


static func _special() -> InputFrame:
	return InputFrame.make(0.0, false, false, false, false, true)


static func _attack() -> InputFrame:
	return InputFrame.make(0.0, false, false, true)


static func _dodge() -> InputFrame:
	return InputFrame.make(-1.0, false, false, false, true)


static func _count(ev: Array, case_name: String) -> int:
	return ev.filter(func(e: Dictionary) -> bool: return e.case == case_name).size()


## Steps `n` frames with nothing pressed; every event.
static func _idle(w: World, n: int) -> Array:
	var ev: Array = []
	for i in n:
		ev.append_array(w.step(InputFrame.neutral()))
	return ev


func _reads(w: World) -> bool:
	return _kind(w, "lira").state == Fighter.St.RECITE


func _reading() -> void:
	var w := _arena()
	var ev := w.step(_special())
	check(_reads(w) and _count(ev, "reciting") == 1, "special on the ground starts the reading")
	check(w.controlled().special_cooldown == 0, "nothing is spent yet")
	# Whatever is pressed but a dodge, she stays where she is and reads.
	var x := w.controlled().pos.x
	ev = []
	for i in 59:
		ev.append_array(w.step(InputFrame.make(1.0, i % 7 == 0, true, i % 5 == 0)))
		if i < 58:
			check_quiet(_reads(w) and w.controlled().pos.x == x and w.controlled().on_ground, "she neither moves, jumps nor swings, frame %d" % i)
	check(_count(ev, "recited") == 0 and _reads(w), "at 59 frames she still reads")
	ev = w.step(InputFrame.neutral())
	check(_count(ev, "recited") == 1 and not _reads(w), "at 60 the reading is finished")
	check(w.controlled().special_cooldown == 720, "and the cooldown starts (%d)" % w.controlled().special_cooldown)
	check(_count(_idle(w, 5), "readingLost") == 0, "a finished reading is not lost")
	check(_count(w.step(_special()), "reciting") == 0, "nothing on cooldown")

	# In the air, or with no awake enemy near, the press is used up and costs nothing.
	w = _arena()
	w.controlled().pos.y = 80.0
	w.controlled().on_ground = false
	ev = w.step(_special())
	ev.append_array(_idle(w, 60))
	check(_count(ev, "reciting") == 0 and w.controlled().special_cooldown == 0, "nothing in the air, nor on landing")
	for c: Array in [[920.0, true], [921.0, false]]:
		w = _arena(0, c[0])
		check((_count(w.step(_special()), "reciting") == 1) == c[1], "an enemy %.0f away: %s" % [float(c[0]) - 400.0, c[1]])
		check(w.controlled().special_cooldown == 0, "and nothing spent")
	w = _arena()
	_kind(w, "dummy").awake = false
	check(not w.recite_open(w.controlled()), "an enemy asleep is no reason to read")
	w = _arena()
	_kind(w, "dummy").pos.y = 221.0
	check(not w.recite_open(w.controlled()), "nor one a floor above")
	var boss := w.fighter(w.spawn("theProtocol", 700.0, 400.0, -1.0))
	boss.awake = true
	check(w.recite_open(w.controlled()), "but a boss in the air is")

	# Carried by a moving platform.
	w = _arena()
	w.step(InputFrame.neutral())
	w.step(_special())
	x = w.controlled().pos.x
	w.platform_deltas[w.controlled().ground_index] = Vec2.new(3.0, 0.0)
	w.step(InputFrame.neutral())
	check(w.controlled().pos.x == x + 3.0 and _reads(w), "a moving platform carries her, still reading")
	# Presses from just before it neither break it nor fire into it.
	w = _arena()
	w.controlled().dodge_buffer = 6
	w.controlled().attack_buffer = 6
	w.step(_special())
	ev = _idle(w, 8)
	check(_reads(w) and _count(ev, "swing") == 0, "a dodge or swing pressed just before does nothing")


## Only failures count: for checks made every frame.
func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(false, what)


## Lira ten frames into a reading, `how` done to her, then a few frames: each way to lose it.
func _lost() -> void:
	var ways := {
		"an enemy's swing": func(w: World) -> void:
			var z := w.fighter(w.spawn("zealot", 440.0, 0.0, -1.0))
			z.awake = true
			z.ai_cooldown = 100000
			z.enter_attack(0)
			z.state_frame = z.current_attack().windup - 1,
		"a hazard": func(w: World) -> void:
			w._hurt(w.index_of(w.controlled_id), 10.0, -1, Vec2.zero(), 260.0, 16, []),
		"a boss's dazzle": func(w: World) -> void:
			var b := w.fighter(w.spawn("lamplighter", 700.0, 0.0, -1.0))
			b.ai_cooldown = 100000
			w._dazzle(b, 600.0, 40, true, []),
		"a dodge": func(w: World) -> void:
			w.step(_dodge()),
		"the ground going": func(w: World) -> void:
			w.controlled().pos.y = 60.0
			w.controlled().on_ground = false,
		"a fall": func(w: World) -> void:
			w.controlled().pos.y = -300.0
			w.controlled().on_ground = false,
		"a blow that kills": func(w: World) -> void:
			w._hurt(w.index_of(w.controlled_id), 1000.0, -1, Vec2.zero(), 0.0, 16, []),
		"being brought back": func(w: World) -> void:
			w.control(_kind(w, "orion").id)
			w.controlled().pos.x = 1800.0,
	}
	for how: String in ways:
		var w := _arena()
		w.step(InputFrame.neutral())
		w.step(_special())
		_idle(w, 10)
		var hp := _kind(w, "lira").hp
		# The dodge steps the world itself, so its events are counted by the flag it leaves.
		(ways[how] as Callable).call(w)
		var ev := _idle(w, 80)
		var me := _kind(w, "lira")
		check(not me.reading and _count(ev, "recited") == 0, "%s: the reading is lost" % how)
		if how != "a dodge":
			check(_count(ev, "readingLost") == 1, "%s: said once (%d)" % [how, _count(ev, "readingLost")])
		check(me.special_cooldown > 80 and me.special_cooldown <= 180, "%s: the short cooldown (%d)" % [how, me.special_cooldown])
		if how == "an enemy's swing":
			check(hp - me.hp == t.zealot.attacks[0].damage * t.hero_damage_scale, "%s: full damage (%.1f)" % [how, hp - me.hp])


## The player keeps the enemies off her as Orion: she reads to the end whatever was pressed or held.
func _guarded() -> void:
	for how: String in ["plainly", "with a dodge pressed", "holding a plate", "holding a plate with a dodge pressed"]:
		var w := _arena()
		w.step(_special())
		_idle(w, 10)
		if how.ends_with("with a dodge pressed"):
			# On cooldown when pressed, so it waits in the buffer across the switch.
			w.controlled().dodge_cooldown = 3
			w.controlled().dodge_buffer = 6
		w.control(_kind(w, "orion").id)
		if how.begins_with("holding a plate"):
			_kind(w, "lira").holding = true
		var x := _kind(w, "lira").pos.x
		var ev := _idle(w, 60)
		check(_count(ev, "recited") == 1 and _count(ev, "readingLost") == 0, "switching to Orion, %s: she finishes" % how)
		check(absf(_kind(w, "lira").pos.x - x) < 60.0, "%s: without leaving her place" % how)
	# An AI Lira does not dodge a swing that is coming; she takes it, and loses the reading.
	var w := _arena()
	w.step(_special())
	_idle(w, 10)
	w.control(_kind(w, "orion").id)
	var z := w.fighter(w.spawn("zealot", 440.0, 0.0, -1.0))
	z.awake = true
	z.ai_cooldown = 100000
	z.enter_attack(0)
	var dodged := false
	var ev: Array = []
	for i in 30:
		ev.append_array(w.step(InputFrame.neutral()))
		dodged = dodged or _kind(w, "lira").state == Fighter.St.DODGE
	check(not dodged and _count(ev, "readingLost") == 1, "left alone she reads on until she is hit")
	# Orion's guard taking the hit for her does not lose it.
	w = _arena(3)
	w.step(_special())
	_idle(w, 10)
	var orion := _kind(w, "orion")
	orion.pos.x = 380.0
	orion.enter(Fighter.St.GUARD_STANCE, 30)
	orion.interpose_for = w.controlled_id
	z = w.fighter(w.spawn("zealot", 440.0, 0.0, -1.0))
	z.awake = true
	z.enter_attack(0)
	z.state_frame = z.current_attack().windup - 1
	ev = _idle(w, 20)
	check(_count(ev, "absorbed") == 1 and _count(ev, "readingLost") == 0 and _reads(w), "a hit Orion takes for her does not break it")


## An arena where she has just finished a reading.
func _lifted(step := 0, foe_x := 800.0) -> World:
	var w := _arena(step, foe_x)
	w.step(_special())
	_idle(w, 60)
	return w


func _lift() -> void:
	var w := _arena()
	w.step(_special())
	_kind(w, "orion").pos.x = 100.0
	var ev := _idle(w, 60)
	var me := _kind(w, "lira")
	var orion := _kind(w, "orion")
	check(me.lift_frames == 360 and orion.lift_frames == 360, "both are lifted for 360 frames (%d, %d)" % [me.lift_frames, orion.lift_frames])
	check(_count(ev, "lifted") == 2 and ev.any(func(e: Dictionary) -> bool: return e.case == "lifted" and e.id == orion.id and e.by == me.id), "said for each, and by whom")
	ev = _idle(w, 359)
	check(_kind(w, "lira").lift_frames == 1 and _count(ev, "unlifted") == 0, "it runs its time")
	ev = _idle(w, 2)
	check(_kind(w, "lira").lift_frames == 0 and _kind(w, "orion").lift_frames == 0 and _count(ev, "unlifted") == 2, "and ends once for each")
	# Orion not with her yet, or fallen: hers alone.
	for how: String in ["asleep", "fallen"]:
		w = _arena()
		w.step(_special())
		orion = _kind(w, "orion")
		if how == "asleep":
			orion.awake = false
			orion.pos.x = 1800.0
		else:
			orion.hp = 0.0
			orion.enter(Fighter.St.DEAD)
		_idle(w, 60)
		check(_kind(w, "lira").lift_frames == 360 and _kind(w, "orion").lift_frames == 0, "Orion %s is not lifted" % how)
	# One falling leaves the other's.
	w = _lifted()
	me = _kind(w, "lira")
	me.hp = 0.0
	me.enter(Fighter.St.DEAD)
	_idle(w, 10)
	check(_kind(w, "orion").lift_frames == 350 and w.controlled().kind == "orion", "Lira falling leaves Orion's lift")
	check(World.from_level(P1.arena([], true), "lira", t, 1).fighters.all(func(f: Fighter) -> bool: return f.lift_frames == 0 and not f.reading),
		"a new world starts with none")


## The damage fighter `kind` does to a dummy with swing `index` (or slot), lifted or not.
func _damage(kind: String, lifted: bool, index: int, staggered := false, slot := "", scale := 1.0) -> float:
	var w := _arena(3, 460.0)
	var f := _kind(w, kind)
	w.control(f.id)
	f = _kind(w, kind)
	f.pos.x = 400.0
	f.facing = 1.0
	if lifted:
		f.lift_frames = 100
	if staggered:
		_kind(w, "dummy").enter(Fighter.St.STAGGERED, 60)
	f.enter_attack(index)
	if slot != "":
		f.slot = slot
		f.slot_attack = Progression.load_default().slot(kind, slot)
	f.swing_scale = scale
	f.hit_ids = {}
	f.state_frame = f.current_attack().windup
	var ev: Array = []
	w._resolve_hits(ev)
	for e: Dictionary in ev:
		if e.case == "hit" and e.attacker == f.id:
			return e.damage
	return -1.0


func _harder() -> void:
	for kind: String in ["lira", "orion"]:
		for i in 2:
			var base: float = t.spec(kind).attacks[i].damage
			check(_damage(kind, false, i) == base, "%s's swing %d is as tuned without a lift" % [kind, i])
			check(is_equal_approx(_damage(kind, true, i), base * 1.3), "and 1.3 times with one (%.2f)" % _damage(kind, true, i))
			check(is_equal_approx(_damage(kind, true, i, true), base * 1.3 * t.stagger_damage_bonus), "on top of a stagger's bonus")
	var follow := Progression.load_default().slot("orion", "follow_through").damage
	check(is_equal_approx(_damage("orion", true, 1, false, "follow_through"), follow * 1.3), "an ability swing too")
	var counter := float(t.orion.special["counterScale"])
	check(is_equal_approx(_damage("orion", true, 1, false, "", counter), t.orion.attacks[1].damage * counter * 1.3), "and Adapt's counter")


## Frames from a press to the end of swing `index`, and the windup and active frames seen on the way.
func _swing_frames(kind: String, lifted: bool, index: int) -> Array:
	var w := _arena(0, 1800.0)
	w.control(_kind(w, kind).id)
	var f := _kind(w, kind)
	if lifted:
		f.lift_frames = 300
	f.enter_attack(index)
	var seen := [0, 0, 0, 0]
	for i in 80:
		var now := _kind(w, kind)
		if now.state != Fighter.St.ATTACK:
			break
		match now.attack_phase():
			Fighter.Phase.WINDUP: seen[0] += 1
			Fighter.Phase.ACTIVE: seen[1] += 1
			Fighter.Phase.RECOVERY: seen[2] += 1
		seen[3] += 1 if now.is_parrying() else 0
		w.step(InputFrame.neutral())
	return seen


func _faster() -> void:
	for kind: String in ["lira", "orion"]:
		for i in 2:
			var a: Specs.AttackSpec = t.spec(kind).attacks[i]
			var parry := t.spec(kind).parry_window
			check(_swing_frames(kind, false, i) == [a.windup, a.active, a.recovery, parry], "%s's swing %d as tuned: %s" % [kind, i, _swing_frames(kind, false, i)])
			@warning_ignore("integer_division")
			var cut := a.recovery - a.recovery / 3
			check(_swing_frames(kind, true, i) == [a.windup, a.active, cut, parry], "lifted, only its recovery is a third shorter: %s" % [_swing_frames(kind, true, i)])
	# An AI Orion's pause: the same draw, a third shorter, and the generator left the same.
	var gaps: Array = []
	var states: Array = []
	for lifted in [false, true]:
		var w := _arena(0, 440.0)
		var o := _kind(w, "orion")
		o.pos.x = 400.0
		o.ai_cooldown = 0
		o.lift_frames = 100 if lifted else 0
		var foes: Array[Fighter] = [_kind(w, "dummy")]
		var allies: Array[Fighter] = [w.controlled(), o]
		Brains.partner(o, foes, allies, t, w.rng)
		gaps.append(o.ai_cooldown)
		states.append(w.rng.double_half_open(0.0, 1.0))
	@warning_ignore("integer_division")
	check(int(gaps[0]) >= 22 and int(gaps[1]) == int(gaps[0]) - int(gaps[0]) / 3, "Orion's pause is a third shorter: %s" % [gaps])
	check(states[0] == states[1], "with the same random numbers after")
