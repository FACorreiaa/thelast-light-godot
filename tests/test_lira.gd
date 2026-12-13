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
