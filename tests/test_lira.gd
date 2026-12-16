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
	_track()
	_turn_the_page()
	_read_on()
	_last_word()
	_wants()
	_bots()
	_record_hall()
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
	# Her story (DEC-033): her own opening, then Seraphine's levels; no longer a preview.
	var mine := GameScene.route("lira")
	check(mine[0] == "record_hall", "she opens at the Record Hall")
	check(mine.slice(1) == GameScene.route("seraphine").slice(1), "then plays the Dawnfaith route")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check((c.route as Dictionary).has("lira"), "she has a route in %s" % c.id)
	var factions: Array = index.factions
	var at := factions.find_custom(func(f: Dictionary) -> bool: return f.id == "dawnfaith" and f.lead == "lira" and f.opening == "record_hall")
	var valen := factions.find_custom(func(f: Dictionary) -> bool: return f.id == "dawnfaith" and f.lead == "valen")
	check(at >= 0 and at == valen + 1, "she is a Dawnfaith lead after Valen, opening at the Record Hall")
	check(not GameScene.PREVIEW_LEADS.has("lira"), "she is no longer a preview lead")


## Her opening teaches Recite: the first enemies wake far enough away for a reading, and the bot, at her real health,
## finishes one before Orion joins and reaches the gate.
func _record_hall() -> void:
	var lv := Level.load_id("record_hall")
	if lv == null:
		check(false, "the Record Hall loads")
		return
	for seed in [1, 2, 3]:
		var w := World.from_level(lv, "lira", t, seed, -1, {}, {"lira": 0, "orion": 0})
		var pilot := Autopilot.new(true)
		var read := false
		var joined := false
		var early := false
		var woke_at := -1.0
		for i in 60 * 120:
			if w.is_over:
				break
			for e: Dictionary in w.step(pilot.input_for(w)):
				read = read or e.case == "recited"
				if e.case == "joined":
					joined = true
					early = read
			if woke_at < 0.0:
				var me := w.controlled()
				for f: Fighter in w.fighters:
					if f.team == "enemy" and f.awake:
						woke_at = absf(f.pos.x - me.pos.x) if woke_at < 0.0 else minf(woke_at, absf(f.pos.x - me.pos.x))
		var hp := 0.0
		for f: Fighter in w.fighters:
			if f.kind == "lira":
				hp = f.hp
		print("record hall, seed %d: complete %s in %.0f s, first wake at %.0f, she ends on %.0f of %.0f" % [seed,
			w.is_complete, w.frame / 60.0, woke_at, hp, t.spec("lira").max_hp])
		check(woke_at >= 300.0, "the first enemies wake at least 300 away, seed %d" % seed)
		check(w.is_complete, "she gets through the Record Hall, seed %d" % seed)
		check(joined and early, "and finishes a reading before Orion joins, seed %d" % seed)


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


func _track() -> void:
	var p := Progression.load_default()
	var list := p.abilities("lira")
	check(list.map(func(a: Dictionary) -> String: return a.name) == ["Turn the Page", "Recite: Read On", "Last Word"], "the three names")
	check(list.map(func(a: Dictionary) -> String: return a.card) == ["A last sweep ends your chain and throws enemies back.",
		"Special again while reading: read on for a longer lift, or lose it all.",
		"Special while the lift holds: end it in one heavy blow."], "and the approved card text")
	check(list.all(func(a: Dictionary) -> bool: return a.has("hint")), "each with a hint")
	if list.size() == 3:
		var s := p.slot("lira", "turn_page")
		check(s.damage == 14.0 and s.reach == 100.0 and not s.both_sides, "Turn the Page's sweep")
		check(p.slot("lira", "last_word").damage == 20.0, "Last Word's base")


## Lira's sweep meets `kind`, `gap` ahead of her, after `setup`. Returns [how far it went, hit, blocked, the fighter, world].
func _sweep(kind: String, setup := Callable(), gap := 70.0, y := 0.0) -> Array:
	var w := _arena(1, 1800.0)
	var e := w.fighter(w.spawn(kind, 400.0 + gap, y, 1.0))
	e.awake = true
	e.ai_cooldown = 100000
	var me := w.controlled()
	w._start_slot(me, "turn_page", InputFrame.neutral(), [])
	me.state_frame = me.current_attack().windup - 1
	if setup.is_valid():
		setup.call(w, e)
	var x := e.pos.x
	var ev := w.step(InputFrame.neutral())
	var hit := _count(ev, "hit") > 0
	var blocked := _count(ev, "blocked") > 0
	var far := 0.0
	for i in 46:
		var f := w.fighter(e.id)
		if f == null or not f.state in [Fighter.St.HITSTUN, Fighter.St.STAGGERED, Fighter.St.FUSE]:
			break
		far = f.pos.x - x
		w.step(InputFrame.neutral())
	return [far, hit, blocked, w.fighter(e.id), w]


func _turn_the_page() -> void:
	# It ends her chain, from step 1.
	for step in [0, 1]:
		var w := _arena(step)
		var slots: Array = []
		for i in 60:
			for e: Dictionary in w.step(_attack()):
				if e.case == "swing" and e.id == w.controlled_id:
					slots.append(e.get("slot", e.index))
		check(slots.slice(0, 3) == ([0, 1, "turn_page"] if step == 1 else [0, 1, 0]), "at step %d her chain is %s" % [step, slots.slice(0, 3)])
	# Whoever it hurts is thrown about 100 units, whatever they were doing.
	var stagger := func(_w: World, e: Fighter) -> void: e.enter(Fighter.St.STAGGERED, 80)
	var mid_swing := func(_w: World, e: Fighter) -> void: e.enter_attack(0)
	var ledge := func(w: World, _e: Fighter) -> void:
		var b: Box = w.platform_boxes[0]
		b.max_x = 500.0
		w.platforms[0].box.max_x = 500.0
	for c: Array in [["ratborn", Callable(), "a ratborn"], ["ratborn", stagger, "a staggered one"], ["smugglerBrute", mid_swing, "a brute mid-swing"],
			["haloDisciple", Callable(), "a hoverer"], ["ratborn", ledge, "one at a ledge"]]:
		var r := _sweep(c[0], c[1])
		check(r[1] and float(r[0]) >= 90.0 and float(r[0]) <= 130.0, "%s is thrown (%.0f)" % [c[2], r[0]])
	# A longer stagger is not cut short.
	var kept := _sweep("ratborn", stagger)
	check((kept[3] as Fighter).state == Fighter.St.STAGGERED, "a parry's stagger is kept")
	# Who is not: bosses, what is rooted, a lit drone, and whoever a shield covers.
	for kind: String in ["swornSpear", "cinderKing", "lineWarden"]:
		var r := _sweep(kind, func(_w: World, e: Fighter) -> void: e.facing = 1.0)
		check(r[1] and absf(r[0]) < 4.0, "%s takes it and stays put (%.1f)" % [kind, r[0]])
	var w2 := _arena(1, 470.0)
	var me := w2.controlled()
	w2._start_slot(me, "turn_page", InputFrame.neutral(), [])
	me.state_frame = me.current_attack().windup - 1
	check(_count(w2.step(InputFrame.neutral()), "hit") == 1, "a rooted dummy is hit")
	_idle(w2, 10)
	check(_kind(w2, "dummy").pos.x == 470.0, "and stays put")
	var lit := _sweep("scrapDrone", func(_w: World, e: Fighter) -> void: e.enter(Fighter.St.FUSE))
	check(lit[3] == null or not (lit[3] as Fighter).thrown, "a lit drone still goes off")
	var shield := _sweep("forgedSoldier", func(_w: World, e: Fighter) -> void: e.facing = -1.0)
	check(shield[2] and not shield[1] and absf(shield[0]) < 1.0, "a front shield stops it")
	# Rock stops the thrown enemy.
	var w3 := World.from_level(_walled_arena(), "lira", t, 1, -1, {}, {"lira": 1})
	me = w3.controlled()
	me.pos.x = 400.0
	me.facing = 1.0
	var rat := w3.fighter(w3.spawn("ratborn", 470.0, 0.0, 1.0))
	rat.ai_cooldown = 100000
	w3._start_slot(me, "turn_page", InputFrame.neutral(), [])
	me.state_frame = me.current_attack().windup - 1
	_idle(w3, 25)
	var stopped := w3.fighter(rat.id).pos.x
	check(stopped > 480.0 and stopped <= 520.0 - rat.spec.width / 2.0 + 0.01, "rock stops it (%.0f)" % stopped)


## The arena with a rock face at x 520.
static func _walled_arena() -> Level:
	var d := {"box": {"minX": 520.0, "minY": -40.0, "maxX": 700.0, "maxY": 400.0}, "oneWay": false,
		"travel": {"x": 0.0, "y": 0.0}, "period": 0, "eclipse": 0}
	return Level.from_data({
		"name": "Walled", "width": 2000.0, "start": {"x": 400.0, "y": 0.0}, "platforms": [P1._plat(-200, 2200, 0), d],
		"hazards": [], "levers": [], "plates": [], "gates": [], "checkpoints": [], "pickups": [], "enemies": [],
		"partner": null, "boss": null, "twin": null, "scenes": [], "exitX": 1900.0, "killY": -260.0})


## Step `step`, a reading with a second press at frame `at` (and a third later); returns [events, world].
func _second_press(step: int, at: int, frames := 120) -> Array:
	var w := _arena(step)
	var ev := w.step(_special())
	for i in frames:
		ev.append_array(w.step(_special() if i + 1 == at or (at > 0 and i + 1 == at + 20) else InputFrame.neutral()))
		if _count(ev, "recited") > 0:
			break
	return [ev, w]


func _read_on() -> void:
	var r := _second_press(2, 20)
	var w: World = r[1]
	check(_count(r[0], "readOn") == 1, "read on once, however often it is pressed")
	check(_kind(w, "lira").lift_frames == 540 and _kind(w, "orion").lift_frames == 540, "the lift lasts 540 frames")
	check(w.frame == 106, "after a reading of 105 (%d)" % (w.frame - 1))
	r = _second_press(1, 20)
	check(_count(r[0], "readOn") == 0 and (r[1] as World).controlled().lift_frames == 360, "at step 1 it does nothing")
	w = _arena(2)
	w.step(_special())
	_idle(w, 13)
	check(_count(w.step(_special()), "readOn") == 0, "not on the 14th frame")
	check(_count(w.step(_special()), "readOn") == 1, "but on the 15th")
	# Hit in the added time: all of it is lost.
	w = _arena(2)
	w.step(_special())
	_idle(w, 30)
	w.step(_special())
	_idle(w, 50)
	check(_reads(w), "she is still reading at frame 81")
	w._hurt(w.index_of(w.controlled_id), 10.0, -1, Vec2.zero(), 0.0, 16, [])
	var ev := _idle(w, 5)
	check(_count(ev, "readingLost") == 1 and w.controlled().lift_frames == 0 and w.controlled().special_cooldown > 170, "a hit in the added time loses it all")
	# The next reading starts plain.
	w.controlled().special_cooldown = 0
	_idle(w, 30)
	w.step(_special())
	check(_reads(w) and w.controlled().state_duration == 60 and not w.controlled().read_on, "the next one starts plain")


## Lira at `step` with `lift` frames left presses special beside a `foe`; returns [damage, events, world].
func _word(step: int, lift: int, foe := "dummy", setup := Callable()) -> Array:
	var w := _arena(step, 1500.0)
	_idle(w, 1)
	var e := w.fighter(w.spawn(foe, 470.0, 0.0, 1.0))
	e.awake = true
	e.ai_cooldown = 100000
	for f: Fighter in w.fighters:
		if f.team == "hero":
			f.lift_frames = lift
	w.controlled().special_cooldown = 300
	if setup.is_valid():
		setup.call(w, e)
	var ev := w.step(_special())
	var cd := w.controlled().special_cooldown
	var lifts := [_kind(w, "lira").lift_frames, _kind(w, "orion").lift_frames]
	var dmg := 0.0
	for i in 40:
		for x: Dictionary in w.step(InputFrame.neutral()):
			ev.append(x)
			if x.case == "hit" and x.attacker == w.controlled_id:
				dmg = x.damage
	return [dmg, ev, w, cd, lifts]


func _last_word() -> void:
	for c: Array in [[360, 50.0], [540, 65.0], [120, 30.0], [11, 20.0]]:
		var r := _word(3, c[0])
		check(is_equal_approx(r[0], c[1]), "with %d frames left it does %.0f (%.1f)" % [c[0], c[1], r[0]])
		check(r[3] == 720 and r[4] == [0, 0], "both lifts end and the cooldown starts again (%d, %s)" % [r[3], r[4]])
		check(_count(r[1], "lastWord") == 1 and _count(r[1], "unlifted") == 2, "said once")
	var low := _word(2, 360)
	check(low[0] == 0.0 and _count(low[1], "lastWord") == 0 and low[4][0] == 359, "below step 3 the press does nothing")
	check(_word(3, 0)[0] == 0.0, "nor without a lift")
	# With Orion fallen, and into thin air: spent all the same.
	var fallen := _word(3, 360, "dummy", func(w: World, _e: Fighter) -> void:
		_kind(w, "orion").hp = 0.0
		_kind(w, "orion").enter(Fighter.St.DEAD))
	check(is_equal_approx(fallen[0], 50.0), "Orion fallen changes nothing")
	var miss := _word(3, 360, "dummy", func(_w: World, e: Fighter) -> void: e.pos.x = 800.0)
	check(miss[0] == 0.0 and miss[4] == [0, 0] and miss[3] == 720, "a miss spends it")
	# A boss stops at its threshold.
	var b := _word(3, 360, "cinderKing", func(_w: World, e: Fighter) -> void:
		e.facing = 1.0
		e.hp = e.spec.max_hp * 0.65 + 5.0)
	var king := _kind(b[2], "cinderKing")
	check(king.phase == 2 and is_equal_approx(king.hp, king.spec.max_hp * 0.65), "a boss still stops at its next phase (%.0f)" % king.hp)
	# No press made while she reads fires it, not even on the last frame.
	for at: int in [58, 59, 60]:
		var w := _arena(3)
		w.step(_special())
		# Read On already used, so the press has nothing left to do.
		w.controlled().read_on = true
		_idle(w, at - 1)
		var ev := w.step(_special())
		ev.append_array(_idle(w, 20))
		check(_count(ev, "lastWord") == 0 and _kind(w, "lira").lift_frames > 0, "a press on frame %d does not fire it" % at)
	# In Orion's hands the special is still Adapt.
	var o := _arena(3)
	o.control(_kind(o, "orion").id)
	_kind(o, "orion").lift_frames = 200
	o.step(_special())
	check(_kind(o, "orion").state == Fighter.St.GUARD_STANCE and _kind(o, "orion").lift_frames == 199, "Orion's special is still his own")


## An arena with no dummy and one awake `kind` at `x`, quiet.
func _facing(kind: String, x: float, step := 0) -> Array:
	var w := World.from_level(P1.arena([], true), "lira", t, 1, -1, {}, {"lira": step, "orion": step})
	w.controlled().pos.x = 400.0
	w.controlled().facing = 1.0
	w.controlled().on_ground = true
	_kind(w, "orion").pos.x = 320.0
	var e := w.fighter(w.spawn(kind, x, 0.0, -1.0))
	e.awake = true
	e.ai_cooldown = 100000
	return [w, e]


func _wants() -> void:
	var r := _facing("zealot", 800.0)
	var w: World = r[0]
	var e: Fighter = r[1]
	var me := w.controlled()
	check(w.recite_wanted(me), "an enemy at 400, nobody near: read")
	me.lift_frames = 100
	check(not w.recite_wanted(me), "not while still lifted")
	me.lift_frames = 0
	me.special_cooldown = 5
	check(not w.recite_wanted(me), "nor on cooldown")
	me.special_cooldown = 0
	e.pos.x = 600.0
	check(not w.recite_wanted(me), "a free enemy at 200: no")
	e.enter(Fighter.St.STAGGERED, 80)
	check(w.recite_wanted(me), "one staggered for 80 frames there: yes")
	e.state_frame = 30
	check(not w.recite_wanted(me), "with 50 left: no")
	e.pos.x = 800.0
	e.enter(Fighter.St.IDLE)
	w.strikes.append(Strike.make(Box.new(360.0, -4.0, 440.0, 90.0), 30, 10, 5.0))
	check(not w.recite_wanted(me), "a marked strike over her: no")
	var alone := _arena()
	check(not alone.recite_wanted(alone.controlled()), "a lone dummy is nothing to read for")
	var b := _facing("theProtocol", 900.0)
	(b[1] as Fighter).enter_attack(6)
	(b[1] as Fighter).state_frame = (b[1] as Fighter).current_attack().windup - 30
	check(not (b[0] as World).recite_wanted((b[0] as World).controlled()), "a long beam winding up across the room: no")

	# Someone a step above is nobody to read for: it would take the high ground meanwhile (the Corona Stair).
	r = _facing("zealot", 800.0)
	w = r[0]
	(r[1] as Fighter).pos.y = 70.0
	check(not w.recite_wanted(w.controlled()), "an enemy a step above: no")
	(r[1] as Fighter).pos.y = 60.0
	check(w.recite_wanted(w.controlled()), "one at about her height: yes")
	# A hazard about to come on beside her.
	r = _facing("zealot", 800.0)
	w = r[0]
	w.level.hazards.append(Level.Hazard.from_data({"box": {"minX": 380.0, "minY": 0.0, "maxX": 420.0, "maxY": 100.0},
		"damage": 10.0, "period": 200, "onFrames": 30, "phase": 160, "warning": 30}))
	check(not w.recite_wanted(w.controlled()), "a hazard due in 40 frames: no")
	w.level.hazards[0].phase = 100
	check(w.recite_wanted(w.controlled()), "one due in 100: yes")
	# Eclipse ground: only while it outlasts the reading and the walk off it.
	var answers := {}
	for at in 480:
		w = World.from_level(P1.bridge(480), "lira", t, 1)
		w.frame = at
		me = w.controlled()
		me.pos.x = 750.0
		me.on_ground = true
		var z := w.fighter(w.spawn("zealot", 1150.0, 0.0, -1.0))
		z.awake = true
		if w.recite_wanted(me):
			check_quiet(w.eclipse_swap_in() > 60, "never with the ground going in %d frames" % w.eclipse_swap_in())
			answers[true] = true
		else:
			answers[false] = true
	check(answers.size() == 2, "on eclipse ground it depends on the time left")

	# Read On, late in the reading, if it is still quiet.
	r = _facing("zealot", 800.0, 2)
	w = r[0]
	me = w.controlled()
	me.reading = true
	me.enter(Fighter.St.RECITE, 60)
	me.state_frame = 20
	check(not w.read_on_wanted(me), "too early to know")
	me.state_frame = 55
	check(w.read_on_wanted(me), "quiet to the end: read on")
	(r[1] as Fighter).pos.x = 560.0
	check(not w.read_on_wanted(me), "someone near: take what there is")
	me.step = 1
	(r[1] as Fighter).pos.x = 800.0
	check(not w.read_on_wanted(me), "nor before step 2")

	# Last Word.
	for c: Array in [["ratborn", 300, 0, 1.0, "on the last enemy near"], ["cinderKing", 300, 0, 0.0, "not on a boss on its feet"],
			["cinderKing", 300, 60, 1.0, "but on a staggered one"], ["cinderKing", 50, 0, 1.0, "or as the lift runs out"]]:
		r = _facing(c[0], 480.0, 3)
		w = r[0]
		me = w.controlled()
		me.lift_frames = c[1]
		if c[2] > 0:
			(r[1] as Fighter).enter(Fighter.St.STAGGERED, c[2])
		check(w.last_word_wanted(me) == c[3], "Last Word %s" % c[4])
		if c[4] == "or as the lift runs out":
			(r[1] as Fighter).pos.x = 800.0
			check(w.last_word_wanted(me) == 0.0, "but not at nobody")
			(r[1] as Fighter).pos.x = 320.0
			check(w.last_word_wanted(me) == -1.0, "and toward whoever it is")
	# Beside the player's Orion she keeps his lift for him until its last second.
	r = _facing("ratborn", 480.0, 3)
	w = r[0]
	me = w.controlled()
	me.lift_frames = 300
	w.control(_kind(w, "orion").id)
	check(w.last_word_wanted(me) == 0.0, "an AI Lira does not spend Orion's lift")
	me.lift_frames = 50
	check(w.last_word_wanted(me) == 1.0, "until it is nearly gone")


func _bots() -> void:
	var pilot := Autopilot.new(true)
	var r := _facing("zealot", 850.0, 3)
	var w: World = r[0]
	(r[1] as Fighter).hp = 1000.0
	var ev: Array = []
	for i in 900:
		ev.append_array(w.step(pilot.input_for(w)))
	check(_count(ev, "recited") >= 1 and _count(ev, "lastWord") >= 1, "the autopilot reads, and spends the lift (%d, %d)" % [_count(ev, "recited"), _count(ev, "lastWord")])
	# It dodges out of a reading when a swing is about to land on her.
	r = _facing("zealot", 800.0)
	w = r[0]
	w.step(_special())
	_idle(w, 10)
	var e: Fighter = w.fighter((r[1] as Fighter).id)
	e.pos.x = 445.0
	# Alone: Orion would stagger the attacker first.
	_kind(w, "orion").hp = 0.0
	_kind(w, "orion").enter(Fighter.St.DEAD)
	e.enter_attack(0)
	var dodged := false
	for i in 20:
		w.step(pilot.input_for(w))
		dodged = dodged or w.controlled().state == Fighter.St.DODGE
	check(dodged and w.controlled().hp == w.controlled().spec.max_hp, "the autopilot dodges out of a reading")
	# Over eclipse ground it does not press the next swing from the air: it would land into 35 frames of it.
	for x: float in [750.0, 300.0]:
		w = World.from_level(P1.bridge(480), "lira", t, 1, -1, {}, {"lira": 2})
		var over := w.controlled()
		over.pos.x = x
		over.pos.y = 40.0
		over.on_ground = false
		over.enter_attack(0)
		over.state_frame = 9
		var rat := w.fighter(w.spawn("ratborn", x + 60.0, 0.0, -1.0))
		rat.awake = true
		var pressed := false
		for n in 8:
			w.frame = 8 + n
			pressed = pressed or pilot.input_for(w).attack
		check(pressed == (x == 300.0), "in the air at %.0f the next swing is %s" % [x, "pressed" if x == 300.0 else "held back"])
	# Under AI, with the player on Orion, she reads too.
	r = _facing("zealot", 850.0)
	w = r[0]
	w.control(_kind(w, "orion").id)
	ev = _idle(w, 120)
	check(_count(ev, "reciting") >= 1, "an AI-run Lira reads")
	# An AI Orion goes for whoever is nearest to her while she reads, and nearest to him otherwise.
	for reading in [false, true]:
		w = _facing("zealot", 480.0)[0]
		var orion := _kind(w, "orion")
		orion.pos.x = 650.0
		orion.ai_cooldown = 100000
		var far := w.fighter(w.spawn("zealot", 800.0, 0.0, -1.0))
		far.awake = true
		var me := w.controlled()
		if reading:
			me.enter(Fighter.St.RECITE, 60)
		var foes: Array[Fighter] = [_kind(w, "zealot"), far]
		var allies: Array[Fighter] = [me, orion]
		var inp := Brains.partner(orion, foes, allies, t, w.rng)
		check((inp.move_x < 0.0) == reading, "she reads %s: Orion heads %.2f" % [reading, inp.move_x])
