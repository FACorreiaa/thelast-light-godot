extends SceneTree
## Swift's level guarantees (LevelTests.swift), now owned by the port: they are the oracle for levels that have no
## Swift golden. Every level can be finished by the autopilot while fighting, every lead's route can be finished,
## and every level can be finished without falling, touching every checkpoint. Heroes get health to spare, so this
## is about routes, not fights.
##   godot --headless --path . -s res://tests/test_levels.gd [-- --level ID] [--lead NAME]

const FRAMES := 60 * 240

var failed := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


func _traverse(level_id: String, seed: int, fights: bool, lead: String) -> Dictionary:
	var t := Tuning.load_default()
	t.caelen.max_hp = 100000.0
	t.seraphine.max_hp = 100000.0
	t.nimue.max_hp = 100000.0
	t.valen.max_hp = 100000.0
	t.elyra.max_hp = 100000.0
	t.lira.max_hp = 100000.0
	t.xaj.max_hp = 100000.0
	# Each level is played at its chapter's step (Progression), as a player arriving there would be.
	var cs := Progression.chapter_step(level_id)
	var world := World.from_level(Level.load_id(level_id), lead, t, seed, -1, {}, {lead: cs, "orion": cs})
	var pilot := Autopilot.new(fights)
	var events: Array = []
	for i in FRAMES:
		if world.is_over:
			break
		events.append_array(world.step(pilot.input_for(world)))
	return {"world": world, "events": events}


func _x(world: World) -> String:
	return "%.0f" % world.controlled().pos.x


func _init() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	var only := ""
	var args := OS.get_cmdline_user_args()
	if args.has("--level"):
		only = args[args.find("--level") + 1]
	var only_lead := ""
	if args.has("--lead"):
		only_lead = args[args.find("--lead") + 1]
	var levels: Array = []
	for l in index.levels:
		var id: String = l if l is String else l.id
		if only == "" or id == only:
			levels.append(id)

	for id: String in levels:
		for seed in [1, 2, 3]:
			var r := _traverse(id, seed, true, "caelen")
			check(r.world.is_complete, "%s seed %d (fighting) stopped at x %s" % [id, seed, _x(r.world)])
		var walk := _traverse(id, 1, false, "caelen")
		var w: World = walk.world
		check(w.is_complete, "%s (walking) stopped at x %s" % [id, _x(w)])
		var fell: Array = (walk.events as Array).filter(func(e): return e.case == "fell" and e.id == w.controlled_id)
		check(fell.is_empty(), "%s: the hero fell" % id)
		var cps: int = (walk.events as Array).filter(func(e): return e.case == "checkpoint").size()
		check(cps == w.level.checkpoints.size(), "%s: %d of %d checkpoints" % [id, cps, w.level.checkpoints.size()])

	for chapter: Dictionary in index.chapters:
		for lead: String in (chapter.route as Dictionary).keys() + GameScene.PREVIEW_LEADS.keys():
			for id: String in chapter.route[GameScene.route_lead(lead)]:
				if (only != "" and id != only) or (only_lead != "" and lead != only_lead):
					continue
				var r := _traverse(id, 1, true, lead)
				check(r.world.is_complete, "%s in %s stopped at x %s" % [lead, id, _x(r.world)])

	_chapter4_cues()
	print("levels: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


## Chapter 4's scenes (DEC-037) fire where their levels cue them. The two boss intros are the first uses of `bossWakes`
## in these arenas: for every lead, each fires on the step the boss itself wakes, and before the scene at the end.
func _chapter4_cues() -> void:
	var cases := {"scaffold_ways": ["scaffold.arrive"], "still_quarter": ["still.arrive"],
		"corona_stair": ["corona.arrive"], "masons_span": ["mason.wake", "mason.end"],
		"heart": ["heart.wake", "heart.end"]}
	var t := Tuning.load_default()
	for spec: Specs.FighterSpec in [t.caelen, t.seraphine, t.nimue, t.valen, t.elyra, t.lira, t.xaj]:
		spec.max_hp = 100000.0
	for id: String in cases:
		var boss := (cases[id] as Array).size() == 2
		for lead: String in (["caelen", "seraphine", "valen", "elyra", "lira", "xaj", "nimue"] if boss else ["caelen"]):
			var cs := Progression.chapter_step(id)
			var world := World.from_level(Level.load_id(id), lead, t, 1, -1, {}, {lead: cs, "orion": cs})
			var pilot := Autopilot.new(true)
			var fired: Array = []
			var woke_step := -1
			var wake_scene_step := -2
			for i in FRAMES:
				if world.is_over:
					break
				for e: Dictionary in world.step(pilot.input_for(world)):
					if e.case == "scene":
						fired.append(e.id)
						if boss and e.id == cases[id][0]:
							wake_scene_step = i
					elif e.case == "woke" and boss and e.id == world.boss_id and woke_step < 0:
						woke_step = i
			check(fired == cases[id], "%s with %s: scenes %s, want %s" % [id, lead, fired, cases[id]])
			if boss:
				check(woke_step >= 0 and wake_scene_step == woke_step,
					"%s with %s: the intro fired on step %d, the boss woke on step %d" % [id, lead, wake_scene_step, woke_step])
