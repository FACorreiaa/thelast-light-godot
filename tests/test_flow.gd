extends SceneTree
## The app around the game: title, faction pick, story, pause, settings, results and the saved place,
## driven through GameApp's methods as the menus call them. Saves go to user://test-flow/, never the real
## save. Run with --headless.

var _bad := 0
var _checks := 0


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_bad += 1
		print("FAIL ", what)


func _init() -> void:
	SaveDir.root = "user://test-flow/"
	for f in ["settings.cfg", "progress.cfg", "story.json", "records.cfg"]:
		DirAccess.remove_absolute(SaveDir.path(f))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## A finger down at `at`, moved by `drag`, and lifted, as a phone sends it.
func _touch(at: Vector2, drag := Vector2.ZERO) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = at
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(2)
	if drag != Vector2.ZERO:
		for k in range(1, 5):
			var d := InputEventScreenDrag.new()
			d.index = 0
			d.position = at + drag * (k / 4.0)
			d.relative = drag / 4.0
			Input.parse_input_event(d)
			await _frames(1)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = at + drag
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(3)


## A gamepad button pressed and let go.
func _pad(button: JoyButton) -> void:
	for pressed in [true, false]:
		var b := InputEventJoypadButton.new()
		b.device = 0
		b.button_index = button
		b.pressed = pressed
		Input.parse_input_event(b)
		await _frames(2)


## The tappable control around the label reading `text`.
func _control(app: GameApp, text: String) -> Control:
	for l: Label in app.menu_root.find_children("*", "Label", true, false):
		if l.text == text and l.is_visible_in_tree():
			var c: Node = l
			while c != null and not (c is Control and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP):
				c = c.get_parent()
			return c
	return null


## Where on screen, in pixels, the HUD's pause button is.
func _pause_button(app: GameApp) -> Vector2:
	var ui := app.scene._ui_scale()
	var h := app.scene.get_viewport_rect().size.y
	var w := app.scene.get_viewport_rect().size.x
	for y in range(0, int(h / ui), 4):
		for x in range(int(w / ui) - 1, 0, -4):
			if app.scene.hud.action_at(Vector2(x, y)) == Hud.Action.PAUSE:
				return Vector2(x * ui, h - y * ui)
	return Vector2(-1, -1)


func _center_of(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _launch() -> GameApp:
	var app: GameApp = load("res://game/game.tscn").instantiate()
	root.add_child(app)
	await _frames(3)
	return app


func _run() -> void:
	# Headless starts with a tiny window; lay out at the project's phone-landscape size so taps land where
	# a player's would.
	print("window was ", root.size)
	root.size = Vector2i(1311, 603)
	await _frames(1)
	var app := await _launch()
	check(app.menu_root.size.x > 800.0, "the menus lay out at phone width: %s" % app.menu_root.size)
	check(app.screen == GameApp.Screen.TITLE, "starts on the title")
	check(not app.has_progress(), "a fresh save has no progress")
	check(app.scene.frozen, "the game is frozen behind the title")

	# Real touches through the menus: one tap acts once, on release, and a drag is not a tap.
	var settings_button := _control(app, "SETTINGS")
	check(settings_button != null, "the title has a settings button")
	if settings_button != null:
		await _touch(_center_of(settings_button))
		await _frames(3)
		check(app.sheet == GameApp.Sheet.SETTINGS, "one tap opens settings and leaves it open")

		var sw: Control = null
		for l: Label in app.menu_root.find_children("*", "Label", true, false):
			if l.text == "Screen shake":
				sw = l.get_parent().get_child(l.get_parent().get_child_count() - 1)
		check(sw != null and app.settings.screen_shake, "settings show the shake switch, on")
		if sw != null:
			await _touch(_center_of(sw))
			check(not app.settings.screen_shake, "one tap on a switch turns it off, once")
			await _touch(_center_of(sw), Vector2(0, 40))
			check(not app.settings.screen_shake, "a drag across a switch does not flip it")
		await _touch(Vector2(4, 4))
		check(app.sheet == GameApp.Sheet.NONE, "a tap outside the panel closes it")
	var chapters_button := _control(app, "CHAPTERS")
	if chapters_button != null:
		await _touch(_center_of(chapters_button))
		check(app.sheet == GameApp.Sheet.CHAPTERS, "one tap opens the chapters")
		var second := _control(app, app.scene.level_names()[1])
		check(second != null, "the chapter list shows the second level")
		if second != null:
			var scroll := app.menu_root.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
			var before := scroll.scroll_vertical
			await _touch(_center_of(second), Vector2(0, -60))
			check(app.screen == GameApp.Screen.TITLE and app.sheet == GameApp.Sheet.CHAPTERS, "scrolling the list starts nothing")
			check(scroll.scroll_vertical > before, "a finger drag scrolls the chapter list (%d -> %d)" % [before, scroll.scroll_vertical])
			scroll.scroll_vertical = 0
			await _frames(2)
			await _touch(_center_of(_control(app, app.scene.level_names()[1])))
			check(app.screen == GameApp.Screen.PLAYING and app.scene.current_level() == 1, "a tap on a level plays it")
	app.screen = GameApp.Screen.TITLE
	await _frames(3)

	# A gamepad alone can get through the menus: focus starts on the main button, the d-pad moves, A acts,
	# B goes back. The ring shows only while the pad is in use.
	check(root.gui_get_focus_owner() == _control(app, "CONTINUE"), "focus starts on the main button")
	var steps := 0
	while root.gui_get_focus_owner() != _control(app, "CHAPTERS") and steps < 4:
		await _pad(JOY_BUTTON_DPAD_DOWN)
		steps += 1
	check(UI.navigating, "a pad press switches to navigating")
	check(steps == 2, "the d-pad walks down the buttons: CONTINUE, NEW GAME, CHAPTERS (%d presses)" % steps)
	await _pad(JOY_BUTTON_A)
	check(app.sheet == GameApp.Sheet.CHAPTERS, "A opens what has focus")
	await _frames(2)
	check(root.gui_get_focus_owner() != null and app.menus.is_ancestor_of(root.gui_get_focus_owner()), "focus moves into the sheet")
	await _pad(JOY_BUTTON_B)
	check(app.sheet == GameApp.Sheet.NONE, "B closes the sheet")
	await _touch(Vector2(4, 4))
	check(not UI.navigating, "a touch hides the focus ring again")

	app.new_game()
	check(app.screen == GameApp.Screen.FACTION_PICK, "new game opens the faction pick")
	app.begin("seraphine")
	check(app.screen == GameApp.Screen.PLAYING and not app.scene.frozen, "choosing a faction plays")
	check(app.scene.lead == "seraphine" and app.scene.current_level() == 0, "seraphine from her opening")
	check(app.story.state.flags.get("lead") == "seraphine", "the story knows the lead")

	# A scene holds the game still until it is read through.
	var ids := app.scene._scene_ids()
	check(not ids.is_empty(), "the opening has scenes")
	if not ids.is_empty():
		check(app.story.begin(ids[0]), "a scene starts")
		var f0 := app.scene.world.frame
		await _frames(10)
		check(app.scene.world.frame == f0, "the world holds still while someone speaks")
		app.pause()
		check(app.screen == GameApp.Screen.PLAYING, "no pause menu over a scene")
		var changes := [0]
		var count := func() -> void: changes[0] += 1
		app.story.changed.connect(count)
		var pause_at := _pause_button(app)
		await _touch(pause_at)
		await _frames(3)
		check(app.screen == GameApp.Screen.PLAYING and not app.scene._pause_requested, "the pause button does nothing over a scene")
		var before: int = changes[0]
		if app.story.is_active() and app.story.runner.choices().is_empty():
			await _touch(Vector2(10, 10))
			check(changes[0] - before == 1, "one tap on the dimmed game moves the scene on one line, not two")
		app.story.changed.disconnect(count)
		var n := 0
		while app.story.is_active() and n < 100:
			if app.story.runner.choices().is_empty():
				app.story.advance()
			else:
				app.story.choose(0)
			n += 1
		check(not app.story.is_active() and app.story.state.seen.has(ids[0]), "the scene ends and is remembered")
		check(not app.story.begin(ids[0]), "a scene seen does not play again")
		await _frames(10)
		check(app.scene.world.frame > f0, "the world moves again after the scene")

	# A choice picked with a pad: the press that picks must not also skip the reply.
	app.story.forget(["awakening.orion"])
	app.story.begin("awakening.orion")
	app.story.advance()
	app.story.advance()
	check(not app.story.runner.choices().is_empty(), "the Orion scene reaches its question")
	UI.navigating = true
	await _frames(3)
	var answer := root.gui_get_focus_owner()
	check(answer != null and app.dialogue.is_ancestor_of(answer), "with a pad the first answer has focus")
	await _pad(JOY_BUTTON_A)
	check(app.story.is_active() and String(app.story.runner.line.text).begins_with("Beside"), "A picks the answer and the reply shows: %s" % (app.story.runner.line.get("text", "(ended)") if app.story.is_active() else "(ended)"))
	app.story.choose(0)
	app.story.advance()
	check(app.story.is_active(), "an advance in the same frame as a choice is ignored")
	while app.story.is_active():
		app.story.advance()
		await _frames(1)
	UI.navigating = false
	await _touch(_pause_button(app))
	await _frames(2)
	check(app.screen == GameApp.Screen.PAUSED and app.scene.frozen, "the pause button pauses, and pausing freezes")
	var f1 := app.scene.world.frame
	await _frames(10)
	check(app.scene.world.frame == f1, "nothing moves while paused")
	# A tap on the menu where the pause button sits must not pause again once play resumes.
	await _touch(_pause_button(app))
	app.resume()
	await _frames(5)
	check(app.screen == GameApp.Screen.PLAYING, "a tap behind the pause menu does not re-pause on resume")
	app.pause()
	await _frames(2)
	await _pad(JOY_BUTTON_START)
	check(app.screen == GameApp.Screen.PLAYING, "Start leaves the pause menu")
	app.pause()
	app.sheet = GameApp.Sheet.SETTINGS
	var s := app.settings.copy()
	s.difficulty = Settings.Difficulty.HARD
	s.volume = 0.25
	app.apply_settings(s)
	check(Settings.load_saved().difficulty == Settings.Difficulty.HARD and is_equal_approx(Settings.load_saved().volume, 0.25), "settings are saved")
	check(is_equal_approx(app.scene.sound.volume, 0.25), "the volume reaches the sound")
	app.restart_level()
	check(is_equal_approx(app.scene.world.tuning.hero_damage_scale, 1.5), "hard difficulty reaches a level started after it")
	check(app.screen == GameApp.Screen.PLAYING and app.sheet == GameApp.Sheet.NONE, "restart resumes and closes the sheet")

	# The results screen, and leaving it for the title: the level counts as done.
	app.result = app.scene._level_result()
	app.screen = GameApp.Screen.RESULTS
	app.quit_to_title()
	check(app.screen == GameApp.Screen.TITLE and app.scene.current_level() == 1, "quitting from results moves on a level")
	check(app.has_progress(), "the title offers Continue")
	var detail := app.continue_detail()
	check(detail.begins_with("Seraphine · "), "continue names the lead and the level: " + detail)

	var list := app.scene.chapter_list()
	var total := 0
	for c: Dictionary in list:
		check(int(c.start) == total, "chapter %s starts where the last ended" % c.id)
		total += (c.names as Array).size()
	var chapters: int = GameScene.chapters().size()
	# A chapter marked hidden (built, writing not approved) is out of every lead's run and the chapter list, and
	# comes back only with the developer override.
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		if not c.get("hidden", false):
			continue
		for lead: String in c.route:
			var run := GameScene.route(lead)
			var full := GameScene.route(lead, true)
			var leaked := (c.route[lead] as Array).filter(func(id: String) -> bool: return run.has(id))
			check(leaked.is_empty() and full.has(c.route[lead][-1]), "%s is hidden from %s's run (leaked %s)" % [c.id, lead, leaked])
		check(list.all(func(e: Dictionary) -> bool: return e.id != c.id), "%s is not in the chapter list" % c.id)
		check(GameScene.chapters(true).any(func(e: Dictionary) -> bool: return e.id == c.id), "%s comes back with --all-chapters" % c.id)
	# The same filter on a made-up list, so it stays checked while no real chapter is hidden.
	var made_up := [{"id": "a"}, {"id": "b", "hidden": true}, {"id": "c", "hidden": false}]
	var id_list := func(l: Array) -> Array: return l.map(func(e: Dictionary) -> String: return e.id)
	check(id_list.call(GameScene.reachable(made_up, false)) == ["a", "c"], "a hidden chapter is left out")
	check(id_list.call(GameScene.reachable(made_up, true)) == ["a", "b", "c"], "--all-chapters keeps a hidden chapter")
	var routed := [{"id": "1", "route": {"nimue": ["a", "b"]}}, {"id": "2", "hidden": true, "route": {"nimue": ["c", "d"]}},
		{"id": "3", "route": {"nimue": ["e"]}}]
	var run := GameScene.route_in(GameScene.reachable(routed, false), "nimue")
	var full := GameScene.route_in(GameScene.reachable(routed, true), "nimue")
	check(run == ["a", "b", "e"] and full == ["a", "b", "c", "d", "e"], "a hidden chapter's levels leave the run: %s" % [run])
	check(GameScene.resume_index(run, full, "b") == 1 and GameScene.resume_index(run, full, "d") == 2
		and GameScene.resume_index(run, full, "zz") == 0, "a save inside a hidden chapter resumes at the next reachable level")
	var tail: Array[String] = ["a", "b"]
	check(GameScene.resume_index(tail, full.slice(0, 4), "c") == 1, "and at the last reachable level when nothing follows")
	check(list.size() == chapters and total == app.scene.level_names().size(), "the chapter list covers the run")
	var last: Dictionary = list[-1]
	app.play_chapter(total - 1)
	# Voice A on screen: on the Heart's level the frame machines' eyes stay dark until the AI speaks, then light.
	# The run's last level is the Heart (Chapter 4, open); if it ever is not, say so rather than skip these checks.
	check(app.scene.world.level.id == "heart", "the run ends on the Heart (%s)" % app.scene.world.level.id)
	if app.scene.world.level.id == "heart":
		var eyes: Array[SkShape] = app.scene.voice_eyes
		check(eyes.size() >= 3 and eyes.all(func(e: SkShape) -> bool: return e.modulate.a < 0.2), "the frame machines start dark")
		app.story.forget(["heart.end"])
		app.story.begin("heart.end")
		await _frames(40)
		check(String(app.story.runner.line.speaker) == "VOICE" and eyes.all(func(e: SkShape) -> bool: return e.modulate.a > 0.5),
			"the frame machines light while the AI speaks")
		while app.story.is_active():
			app.story.advance()
			await _frames(1)
		await _frames(60)
		check(eyes.all(func(e: SkShape) -> bool: return e.modulate.a < 0.3), "and go dark again after")
	app.result = app.scene._level_result()
	check(app.result.is_final and String(app.result.ending) == String(last.ending), "the last level ends the game")
	app.screen = GameApp.Screen.RESULTS
	app.finish_chapter()
	check(String(last.epilogue) != "", "the last chapter has an epilogue")
	if String(last.epilogue) != "":
		# The epilogue plays first, over the still arena, then the way out the player chose.
		check(app.story.is_active() and app.story.runner.scene_id == String(last.epilogue) and app.screen == GameApp.Screen.PLAYING,
			"leaving the last results screen plays the chapter's epilogue")
		# The level is finished behind the epilogue; a press right after its last line must not rebuild it.
		app.scene.world.is_complete = true
		app.scene.world.is_over = true
		var said: Array = []
		while app.story.is_active() and said.size() < 10:
			said.append(String(app.story.runner.line.speaker))
			app.story.advance()
			await _frames(1)
		check(said == ["SERAPHINE", "ORION"], "the epilogue is the lead's line, then Orion's: %s" % [said])
		var level_before := app.scene.current_level()
		var key := InputEventKey.new()
		key.physical_keycode = KEY_J
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await _frames(2)
		key.pressed = false
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		# The epilogue's own exit may already have run (it polls every 0.1 s) and moved Continue to the chapter's start;
		# the bug this guards against rebuilt the run's first level.
		check(app.scene.current_level() in [level_before, int(last.start)], "a press after the epilogue does not restart the level (%d, was %d)"
			% [app.scene.current_level(), level_before])
		await create_timer(0.3).timeout
	check(app.screen == GameApp.Screen.TITLE and app.scene.current_level() == int(last.start), "after the end, Continue is the last chapter again")

	# A relaunch finds the same place and the same decisions.
	var flags := app.story.state.flags.duplicate()
	var at := app.scene.current_level()
	app.queue_free()
	await _frames(2)
	var again := await _launch()
	check(again.scene.lead == "seraphine" and again.scene.current_level() == at, "the place survives a relaunch")
	check(again.story.state.flags == flags, "the decisions survive a relaunch")
	check(again.settings.difficulty == Settings.Difficulty.HARD, "the settings survive a relaunch")
	again.training_room()
	check(again.scene.mode == GameScene.Mode.ROOM and again.screen == GameApp.Screen.PLAYING, "the training room plays")
	again.queue_free()
	await _frames(2)
	await _progression()
	await _progression2()
	await _preview_lead()
	await _valen_run()
	await _elyra_run()
	await _lira_run()
	await _xaj_run()
	await _hero_pick()
	await _records()
	await _last_stand()
	await _play_layer_drawn()
	await _boss_tip_once()
	_hud_fits()
	await _valen_drawn()
	await _elyra_drawn()
	await _lira_drawn()
	await _xaj_drawn()
	for f in ["settings.cfg", "progress.cfg", "story.json", "records.cfg"]:
		DirAccess.remove_absolute(SaveDir.path(f))
	print("flow: %d checks, %d failed" % [_checks, _bad])
	quit(1 if _bad > 0 else 0)


## Hero progression in the app: steps are earned at the Chapter 1-3 bosses, saved per lead, migrated from old saves,
## reset by a New Game, and kept across a restart.
func _progression() -> void:
	check(GameScene.effective_step(0, "heart", -1) == 3 and GameScene.effective_step(3, "awakening", -1) == 3
		and GameScene.effective_step(3, "heart", 0) == 0, "effective steps: chapter floor, earned kept, --steps wins")
	var app := await _launch()
	app.begin("caelen")
	await _frames(2)
	check(app.scene.earned_step == 0, "a new run starts at step 0")
	var results: Array = []
	app.scene.level_completed.connect(func(r: Dictionary) -> void: results.append(r))
	var protocol := GameScene.route("caelen").find("protocol")
	app.scene.play_level(protocol)
	app.scene._complete_level()
	check(app.scene.earned_step == 1, "beating the Protocol earns step 1 (%d)" % app.scene.earned_step)
	var names: Array = (results[-1].get("unlocks", []) as Array).map(func(u: Dictionary) -> String: return u.name) if not results.is_empty() else []
	check(names == ["Riposte", "Follow-Through"], "the results list the lead's unlock, then Orion's: %s" % [names])
	await create_timer(1.6).timeout
	var texts: Array = []
	for l: Label in app.menu_root.find_children("*", "Label", true, false):
		texts.append(l.text)
	check(texts.has("NEW ABILITY") and texts.has("Riposte") and texts.has("Follow-Through"), "the results screen shows the NEW ABILITY cards")
	# The first parry at step 1 shows Riposte's hint once.
	app.scene.play_level(protocol)
	app.screen = GameApp.Screen.PLAYING
	var me: Fighter = app.scene.world.controlled()
	var parried := [{"case": "parried", "by": me.id, "attacker": -1, "at": me.pos.copy()}]
	app.scene.hud.hint.text = ""
	app.scene._react(parried)
	check(app.scene.hud.hint.text == "Attack now: Riposte" and app.scene.seen.has("caelen.riposte"), "the first parry shows Riposte's hint (%s)" % app.scene.hud.hint.text)
	app.scene.hud.hint.text = ""
	app.scene._react(parried)
	check(app.scene.hud.hint.text == "", "and only once")
	app.scene.play_level(protocol)
	app.scene._complete_level()
	check((results[-1].get("unlocks", []) as Array).is_empty(), "replaying the Protocol unlocks nothing new")
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(int(cfg.get_value("progress", "steps_caelen", -1)) == 1, "the step is saved for the lead")
	# Review Focus 2: a restart keeps the earned step, on a level whose chapter would give less (Chapter 1: 0).
	app.scene.play_level(GameScene.route("caelen").find("awakening"))
	check(app.scene.world.controlled().step == 1, "a Chapter 1 level replays at the earned step (%d)" % app.scene.world.controlled().step)
	for fresh in [false, true]:
		app.scene._restart(fresh)
		check(app.scene.world.controlled().step == 1 and app.scene.world.fighter(_orion_id(app.scene.world)).step == 1,
			"a restart (fresh %s) keeps the step for both heroes" % fresh)
	# Hints follow the hero in hand and the swing's slot: Orion's counter is not a Follow-Through moment, the
	# counter cuts both ways only on a counter, and a boss mark teaches nothing about shields.
	app.scene.play_level(GameScene.route("caelen").find("heart"))
	var hw: World = app.scene.world
	var lead: Fighter = hw.controlled()
	hw.control(_orion_id(hw))
	var orion: Fighter = hw.controlled()
	app.scene.seen.clear()
	app.scene.hud.hint.text = ""
	app.scene._react([{"case": "swing", "id": orion.id, "index": 1, "slot": "counter"}])
	check(app.scene.hud.hint.text == "Your counter cuts both ways", "Orion's counter shows Answer for Both's hint, not Follow-Through's (%s)" % app.scene.hud.hint.text)
	app.scene.hud.hint.text = ""
	app.scene._react([{"case": "swing", "id": orion.id, "index": 1}])
	check(app.scene.hud.hint.text == "Attack again: Follow-Through", "his kit's second swing shows Follow-Through's (%s)" % app.scene.hud.hint.text)
	app.scene.hud.hint.text = ""
	app.scene._react([{"case": "absorbed", "by": orion.id, "attacker": -1, "at": orion.pos.copy()}])
	check(app.scene.hud.hint.text == "", "an absorb alone shows nothing (%s)" % app.scene.hud.hint.text)
	hw.control(lead.id)
	app.scene.hud.hint.text = ""
	app.scene._react([{"case": "commanded", "by": lead.id, "target": hw.boss().id}])
	check(app.scene.hud.hint.text == "" and not app.scene.seen.has("caelen.break_guard"), "marking a boss shows no Break Guard hint (%s)" % app.scene.hud.hint.text)
	app.scene.steps_override = 0
	app.scene._restart(false)
	check(app.scene.world.controlled().step == 0, "--steps overrides it")
	app.scene.steps_override = -1
	# A New Game resets the lead's step.
	app.begin("caelen")
	await _frames(2)
	cfg.load(SaveDir.path("progress.cfg"))
	check(app.scene.earned_step == 0 and int(cfg.get_value("progress", "steps_caelen", -1)) == 0, "a New Game resets the step")
	# Jumping to Chapter 3 from the chapter list and beating its boss: only the step-3 abilities are new.
	var end3 := -1
	for i in GameScene.route("caelen").size():
		var c: Dictionary = app.scene.chapter_at(i)
		if int(c.number) == 3 and i + 1 == int(c.start) + (c.names as Array).size():
			end3 = i
	app.scene.play_level(end3)
	app.scene._complete_level()
	var jumped: Array = (results[-1].get("unlocks", []) as Array).map(func(u: Dictionary) -> String: return u.name)
	check(app.scene.earned_step == 3 and jumped == ["Full Arc", "Interpose"], "a jump to Chapter 3's boss shows only step 3's cards: %s" % [jumped])
	# Another lead's saved steps survive this lead's saves.
	cfg.load(SaveDir.path("progress.cfg"))
	cfg.set_value("progress", "steps_seraphine", 2)
	cfg.save(SaveDir.path("progress.cfg"))
	app.scene._save_progress()
	cfg = ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(int(cfg.get_value("progress", "steps_seraphine", -1)) == 2 and int(cfg.get_value("progress", "steps_caelen", -1)) == 3,
		"saving one lead keeps the other's steps")
	app.queue_free()
	await _frames(2)
	# Review Focus 3: an old save on a Chapter 4 level, with no steps key, plays at step 3.
	var old := ConfigFile.new()
	old.set_value("progress", "lead", "caelen")
	old.set_value("progress", "level", "masons_span")
	old.save(SaveDir.path("progress.cfg"))
	var later := await _launch()
	check(later.scene.earned_step == 3, "an old Chapter 4 save migrates to step 3 (%d)" % later.scene.earned_step)
	later.queue_free()
	await _frames(2)


## Slice 2: Seraphine's and Nimue's unlocks, hints and effects in the app.
func _progression2() -> void:
	var unlocks := {"seraphine": ["Binding Bolt", "Follow-Through"], "nimue": ["Slip Behind", "Follow-Through"]}
	for lead: String in ["seraphine", "nimue"]:
		var app := await _launch()
		app.begin(lead)
		await _frames(2)
		var results: Array = []
		app.scene.level_completed.connect(func(r: Dictionary) -> void: results.append(r))
		app.scene.play_level(GameScene.route(lead).find("protocol"))
		app.scene._complete_level()
		var names: Array = (results[-1].get("unlocks", []) as Array).map(func(u: Dictionary) -> String: return u.name) if not results.is_empty() else []
		check(names == unlocks[lead], "%s beating the Protocol unlocks %s (%s)" % [lead, unlocks[lead], names])
		app.queue_free()
		await _frames(2)

	var app := await _launch()
	app.begin("nimue")
	await _frames(2)
	app.scene.steps_override = 1
	app.scene.play_level(GameScene.route("nimue").find("protocol"))
	app.screen = GameApp.Screen.PLAYING
	var me: Fighter = app.scene.world.controlled()
	var shadowed := [{"case": "shadowed", "id": me.id, "target": -1}]
	app.scene.seen.clear()
	app.scene.hud.hint.text = ""
	app.scene._react(shadowed)
	check(app.scene.hud.hint.text == "Attack now: Slip Behind", "Nimue's first Slip Behind window shows its hint (%s)" % app.scene.hud.hint.text)
	app.scene.hud.hint.text = ""
	app.scene._react(shadowed)
	check(app.scene.hud.hint.text == "", "and only once")
	app.scene.steps_override = 3
	app.scene._restart(false)
	var w: World = app.scene.world
	me = w.controlled()
	var at := me.pos.copy()
	app.scene.unhandled.clear()
	app.scene._react([{"case": "decoyBurst", "id": me.id, "by": me.id, "at": at, "radius": 140.0},
		{"case": "switched", "id": me.id, "decoy": me.id, "from": at, "to": at},
		{"case": "sheltered", "id": me.id}])
	app.scene._react([{"case": "shadowed", "id": me.id, "target": -1}, {"case": "warded", "id": me.id, "by": me.id},
		{"case": "switchReady", "by": me.id}])
	check(app.scene.unhandled.is_empty(), "every slice-2 event draws without error (missing: %s)" % [app.scene.unhandled])
	app.queue_free()
	await _frames(2)

	app = await _launch()
	app.begin("seraphine")
	await _frames(2)
	app.scene.steps_override = 2
	app.scene.play_level(GameScene.route("seraphine").find("protocol"))
	app.screen = GameApp.Screen.PLAYING
	me = app.scene.world.controlled()
	app.scene.seen.clear()
	app.scene.hud.hint.text = ""
	app.scene._react([{"case": "warded", "id": me.id, "by": me.id}])
	check(app.scene.hud.hint.text == "Your heal also shields from the next hit", "Seraphine's first ward shows Shelter's hint (%s)" % app.scene.hud.hint.text)
	me.shelter_frames = 100
	app.scene._draw_frame()
	var node: FighterNode = app.scene.nodes.get(me.id)
	if node != null:
		node.sync(me, 10, true)
		check(node.shelter.visible, "a warded hero shows the Shelter ring")
		me.shelter_frames = 0
		node.sync(me, 11, true)
		check(not node.shelter.visible, "and loses it when the ward is gone")
	else:
		check(false, "the scene has a node for Seraphine")
	app.scene.steps_override = -1
	app.queue_free()
	await _frames(2)


## Valen, his wall, its hits and his abilities in the app.
func _valen_drawn() -> void:
	var app := await _launch()
	app.scene.begin_as("valen")
	await _frames(2)
	app.scene.steps_override = 3
	app.scene.play_level(2)
	app.screen = GameApp.Screen.PLAYING
	var me: Fighter = app.scene.world.controlled()
	app.scene._draw_frame()
	var node: FighterNode = app.scene.nodes[me.id]
	check(node.weapon != null and node.eye != null and node.rim == Palette.GOLD, "Valen has a figure of his own")
	node.sync(me, 1, true)
	check(not node.wall.visible, "no wall until he holds")
	me.enter(Fighter.St.HOLD_LINE, 120)
	node.sync(me, 2, true)
	var edge := node.to_global(Vector2(node.wall.position.x, 0.0)).x - node.global_position.x
	check(node.wall.visible and absf(absf(edge / node.global_scale.x) - me.spec.width / 2.0) < 0.01, "the wall stands at his front edge while he holds (%.1f)" % edge)
	var at := me.pos.copy()
	app.scene.unhandled.clear()
	app.scene.seen.clear()
	for c: Array in [[{"case": "heldLine", "id": me.id}, "Attack now: Answering Light"],
			[{"case": "walled", "by": me.id, "attacker": -1, "target": me.id, "at": at}, "Walk forward while you hold the line"],
			[{"case": "shouldered", "id": me.id, "target": -1, "at": at}, "Dodge into enemies to knock them down"]]:
		app.scene.hud.hint.text = ""
		app.scene._react([c[0]])
		check(app.scene.hud.hint.text == c[1], "the first %s shows its hint (%s)" % [c[0].case, app.scene.hud.hint.text])
	check(app.scene.unhandled.is_empty(), "every event of his draws (missing: %s)" % [app.scene.unhandled])
	check(node.wall_flash > 0, "a hit on the wall flashes it")
	# Answering Light throws the pane forward.
	me.enter_attack(1)
	me.slot = "answering_light"
	me.slot_attack = Progression.load_default().slot("valen", "answering_light")
	me.state_frame = me.slot_attack.windup
	var before := node.get_child_count()
	node.sync(me, 3, true)
	check(not node.wall.visible and node.get_child_count() > before, "Answering Light throws the wall")
	app.scene.steps_override = -1
	app.queue_free()
	await _frames(2)


## Elyra, Rewire's marks and her abilities in the app.
func _elyra_drawn() -> void:
	var app := await _launch()
	app.scene.begin_as("elyra")
	await _frames(2)
	app.scene.steps_override = 3
	app.scene.play_level(2)
	app.screen = GameApp.Screen.PLAYING
	var me: Fighter = app.scene.world.controlled()
	app.scene._draw_frame()
	var node: FighterNode = app.scene.nodes[me.id]
	check(node.weapon != null and node.eye != null and node.rim == Palette.CYAN and node.figure.get_child_count() > 3,
		"Elyra has a figure of her own")
	# A machine she turns wears her cyan; a person she jolts sparks.
	var foe: Fighter = null
	for f: Fighter in app.scene.world.fighters:
		if f.team == "enemy" and f.kind in ["scrapDrone", "forgedSoldier"]:
			foe = f
			break
	check(foe != null, "a machine to turn")
	if foe != null:
		var fnode: FighterNode = app.scene.nodes[foe.id]
		fnode.sync(foe, 1)
		check(not fnode.turned.visible, "no outline before")
		foe.turned_frames = 100
		foe.turned_by = me.id
		fnode.sync(foe, 2)
		check(fnode.turned.visible and fnode.eye.fill_color == Palette.CYAN, "turned: a cyan outline and eye")
		foe.turned_frames = 0
		foe.turned_by = -1
		fnode.sync(foe, 3)
		check(not fnode.turned.visible and fnode.eye.fill_color == fnode.rim, "back: its own eye")
		foe.jolted_frames = 50
		fnode.sync(foe, 4)
		check(fnode.jolt.visible, "jolted: sparks")
		foe.jolted_frames = 0
		fnode.sync(foe, 5)
		check(not fnode.jolt.visible, "no sparks after")
	var at := me.pos.copy()
	var fid: int = foe.id if foe != null else -1
	app.scene.unhandled.clear()
	app.scene.seen.clear()
	for c: Array in [[{"case": "swing", "id": me.id, "index": 1}, "Attack again: Tether"],
			[{"case": "rewired", "id": fid, "by": me.id}, "Rewire now takes a second enemy nearby"],
			[{"case": "rewired", "id": fid, "by": me.id}, "Special again: Overclock"]]:
		app.scene.hud.hint.text = ""
		app.scene._react([c[0]])
		check(app.scene.hud.hint.text == c[1], "the %s shows its hint (%s)" % [c[0].case, app.scene.hud.hint.text])
	app.scene._react([{"case": "jolted", "id": fid, "by": me.id}, {"case": "cancelled", "id": fid, "by": me.id},
		{"case": "unrewired", "id": fid}, {"case": "pulled", "id": fid, "by": me.id, "to": at.x},
		{"case": "overclocked", "id": fid, "by": me.id}, {"case": "backfired", "id": fid, "by": me.id},
		{"case": "burnedOut", "id": fid}])
	check(app.scene.unhandled.is_empty(), "every event of hers draws (missing: %s)" % [app.scene.unhandled])
	app.scene.steps_override = -1
	app.queue_free()
	await _frames(2)


## Lira, her reading and the lift in the app.
func _lira_drawn() -> void:
	var app := await _launch()
	app.scene.begin_as("lira")
	await _frames(2)
	app.scene.steps_override = 3
	app.scene.play_level(2)
	app.screen = GameApp.Screen.PLAYING
	var me: Fighter = app.scene.world.controlled()
	app.scene._draw_frame()
	var node: FighterNode = app.scene.nodes[me.id]
	check(node.weapon != null and node.eye != null and node.rim == Palette.GOLD and node.figure.get_child_count() > 3,
		"Lira has a figure of her own")
	node.sync(me, 1, true)
	check(not node.page.visible and not node.lift.visible, "no page and no lines before she reads")
	me.enter(Fighter.St.RECITE, 60)
	me.state_frame = 10
	node.sync(me, 2, true)
	var early := _lit_lines(node)
	me.state_frame = 50
	node.sync(me, 3, true)
	check(node.page.visible and _lit_lines(node) > early and early >= 1, "the page fills as she reads (%d, then %d lines)" % [early, _lit_lines(node)])
	# The figure is mirrored to face left, so the page stays in front of her either way.
	for way: float in [1.0, -1.0]:
		me.facing = way
		node.sync(me, 3, true)
		check((node.page.global_position.x - node.global_position.x) * way > 0.0, "the page is in front of her, facing %.0f" % way)
	me.enter(Fighter.St.IDLE)
	me.lift_frames = 300
	node.sync(me, 4, true)
	check(not node.page.visible and node.lift.visible, "the lift: lines around her, the page gone")
	me.lift_frames = 0
	node.sync(me, 5, true)
	check(not node.lift.visible, "and none after")
	app.scene.unhandled.clear()
	app.scene.seen.clear()
	for c: Array in [[{"case": "swing", "id": me.id, "index": 1}, "Attack again: Turn the Page"],
			[{"case": "reciting", "id": me.id}, "Special again: read on"],
			[{"case": "recited", "id": me.id, "frames": 360}, "Special again: Last Word"]]:
		app.scene.hud.hint.text = ""
		app.scene._react([c[0]])
		check(app.scene.hud.hint.text == c[1], "the first %s shows its hint (%s)" % [c[0].case, app.scene.hud.hint.text])
	app.scene._react([{"case": "readOn", "id": me.id}, {"case": "readingLost", "id": me.id}, {"case": "lifted", "id": me.id, "by": me.id},
		{"case": "unlifted", "id": me.id}, {"case": "lastWord", "id": me.id, "frames": 300}, {"case": "thrown", "id": me.id, "by": me.id},
		{"case": "swing", "id": me.id, "index": 1, "slot": "turn_page"}, {"case": "swing", "id": me.id, "index": 1, "slot": "last_word"}])
	check(app.scene.unhandled.is_empty(), "every event of hers draws (missing: %s)" % [app.scene.unhandled])
	app.scene.steps_override = -1
	app.queue_free()
	await _frames(2)


## Xaj: his figure, the reach, the spark while he holds a blow, an emptied swing, and every event of his.
func _xaj_drawn() -> void:
	var app := await _launch()
	app.scene.begin_as("xaj")
	await _frames(2)
	app.scene.steps_override = 3
	app.scene.play_level(2)
	app.screen = GameApp.Screen.PLAYING
	var w: World = app.scene.world
	var me: Fighter = w.controlled()
	app.scene._draw_frame()
	var node: FighterNode = app.scene.nodes[me.id]
	check(node.weapon != null and node.eye != null and node.rim == Palette.VIOLET and node.figure.get_child_count() > 3
		and node.off_knife != null, "Xaj has a figure of his own, two knives")
	check(GameScene.special_name(me.spec.special) == "SNATCH", "his special reads SNATCH")
	check(DialogueView.colour_for("XAJ") == DialogueView.colour_for("NIMUE"), "his name is in the Lantern Cities' colour")
	node.sync(me, 1, true)
	check(not node.hook.visible and not node.spark.visible, "no reach and no spark at rest")
	me.enter(Fighter.St.SNATCH, 18)
	me.state_frame = 6
	node.sync(me, 2, true)
	check(node.hook.visible and not node.spark.visible, "the hooked reach while he snatches")
	me.enter(Fighter.St.IDLE)
	me.stolen_frames = 240
	node.sync(me, 3, true)
	var full := node.spark.modulate.a
	me.stolen_frames = 30
	node.sync(me, 4, true)
	check(not node.hook.visible and node.spark.visible and node.spark.modulate.a < full,
		"the spark at his off hand fades as the held blow runs out (%.2f, then %.2f)" % [full, node.spark.modulate.a])
	me.stolen_frames = 0
	node.sync(me, 5, true)
	check(not node.spark.visible, "and is gone with it")
	# An emptied swing shows its motion without its trail.
	var trails: Array[int] = []
	for empty: bool in [false, true]:
		var foe := w.fighter(w.spawn("smugglerBrute", me.pos.x + 200.0, me.pos.y, -1.0))
		var fn := FighterNode.new("smugglerBrute")
		app.scene.add_child(fn)
		foe.enter_attack(0)
		foe.emptied = empty
		foe.state_frame = foe.current_attack().windup
		var before := fn.figure.get_child_count()
		fn.sync(foe, 6)
		trails.append(fn.figure.get_child_count() - before)
		fn.queue_free()
	check(trails[0] > 0 and trails[1] == 0, "an emptied swing draws no trail (%s)" % [trails])
	app.scene.unhandled.clear()
	app.scene.seen.clear()
	var foe_id := w.spawn("smugglerBrute", me.pos.x + 300.0, me.pos.y, -1.0)
	for c: Array in [[{"case": "swing", "id": me.id, "index": 1}, "Attack again: Closing Cut"],
			[{"case": "snatchMissed", "id": me.id}, "No swing to take: Short Change"],
			[{"case": "snatched", "id": me.id, "target": foe_id, "damage": 12.0}, "Special again: Double Cross"]]:
		app.scene.hud.hint.text = ""
		app.scene._react([c[0]])
		check(app.scene.hud.hint.text == c[1], "the first %s shows its hint (%s)" % [c[0].case, app.scene.hud.hint.text])
	app.scene._react([{"case": "doubleCrossed", "id": me.id, "target": foe_id, "damage": 12.0},
		{"case": "shorted", "id": me.id, "target": foe_id}, {"case": "stolenLost", "id": me.id},
		{"case": "swing", "id": me.id, "index": 2, "slot": "closing_cut"}])
	check(app.scene.unhandled.is_empty(), "every event of his draws (missing: %s)" % [app.scene.unhandled])
	app.scene.steps_override = -1
	app.queue_free()
	await _frames(2)


static func _lit_lines(node: FighterNode) -> int:
	return node.page_lines.filter(func(l: SkShape) -> bool: return l.visible).size()


static func _orion_id(w: World) -> int:
	for f: Fighter in w.fighters:
		if f.kind == "orion":
			return f.id
	return -1


static func _bytes(dir: String, file: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(dir.path_join(file))


## A preview lead (GameScene.PREVIEW_LEADS, `--lead <name>`) leaves the player's own run alone: nothing is saved,
## forgotten or told. Skipped while no hero is in preview.
func _preview_lead() -> void:
	if GameScene.PREVIEW_LEADS.is_empty():
		return
	var preview: String = GameScene.PREVIEW_LEADS.keys()[0]
	var app := await _launch()
	app.begin("seraphine")
	await _frames(2)
	app.scene.seen.append("seraphine.binding_bolt")
	app.scene.play_level(2)
	app.story.runner = null
	app.story.state.seen["hall.enter"] = true
	app.story._save()
	var dir := ProjectSettings.globalize_path(SaveDir.root)
	var progress := _bytes(dir, "progress.cfg")
	var told := _bytes(dir, "story.json")
	check(progress.size() > 0 and told.size() > 0, "there is a save to protect")
	# In the app: his run starts, a level is cleared, a hint is shown, a scene is cued.
	app.scene.begin_as(preview)
	await _frames(2)
	check(app.scene.lead == preview and app.scene.world.controlled().kind == preview, "a preview lead can be played")
	check(not app.story.begin("protocol.end") and not app.story.is_active(), "no scene plays for a preview lead")
	app.scene._save_progress()
	app.scene._complete_level()
	app.scene._restart(true)
	check(_bytes(dir, "progress.cfg") == progress, "a preview lead saves no progress")
	check(_bytes(dir, "story.json") == told, "a preview lead forgets and records no scenes")
	# A New Game as an ordinary lead saves again.
	app.begin("nimue")
	await _frames(2)
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(String(cfg.get_value("progress", "lead", "")) == "nimue", "the next ordinary lead saves again")
	check(app.story.state.flags.get("lead") == "nimue" and _bytes(dir, "story.json") != told, "and is told her story again")
	app.queue_free()
	await _frames(2)
	# From the command line. A launch into a level forgets its scenes, so the save must have seen this one.
	var state := Story.State.from_json(JSON.parse_string(_bytes(dir, "story.json").get_string_from_utf8()))
	state.seen["hall.enter"] = true
	var file := FileAccess.open(SaveDir.path("story.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(state.to_json()))
	file.close()
	progress = _bytes(dir, "progress.cfg")
	told = _bytes(dir, "story.json")
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--", "--save-dir", dir, "--lead", preview, "--level", "2", "--smoke", "120"], out, true)
	check(code == 0 and str(out).contains("level=2") and str(out).contains("story=idle") and not str(out).contains("SCRIPT ERROR"),
		"launching with --lead <preview> plays the level, with no scene (%d)" % code)
	check(_bytes(dir, "progress.cfg") == progress and _bytes(dir, "story.json") == told, "and leaves both save files as they were")


## Valen is an ordinary lead now (DEC-026): a New Game as him opens at the Breach, plays his scene and saves.
func _valen_run() -> void:
	var app := await _launch()
	app.begin("valen")
	await _frames(2)
	check(not app.story.muted and app.scene.lead == "valen", "his story is not muted")
	check(app.scene.world.level.name == "The Breach", "his run opens at the Breach")
	check(app.story.is_active() and app.story.runner.scene_id == "breach.arrive", "and his arrival plays")
	check(app.story.state.flags.get("lead") == "valen", "the story knows its lead")
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(String(cfg.get_value("progress", "lead", "")) == "valen" and String(cfg.get_value("progress", "level", "")) == "breach",
		"his run is saved")
	app.queue_free()
	await _frames(2)


## So is Elyra (DEC-029): her New Game opens at the Repair Bay, plays her scene and saves.
func _elyra_run() -> void:
	var app := await _launch()
	app.begin("elyra")
	await _frames(2)
	check(not app.story.muted and app.scene.lead == "elyra", "her story is not muted")
	check(app.scene.world.level.name == "The Repair Bay", "her run opens at the Repair Bay")
	check(app.story.is_active() and app.story.runner.scene_id == "repair.arrive", "and her arrival plays")
	check(app.story.state.flags.get("lead") == "elyra", "the story knows its lead")
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(String(cfg.get_value("progress", "lead", "")) == "elyra" and String(cfg.get_value("progress", "level", "")) == "repair_bay",
		"her run is saved")
	app.queue_free()
	await _frames(2)


## And Lira (DEC-033): her New Game opens at the Record Hall, plays her scene and saves.
func _lira_run() -> void:
	var app := await _launch()
	app.begin("lira")
	await _frames(2)
	check(not app.story.muted and app.scene.lead == "lira", "her story is not muted")
	check(app.scene.world.level.name == "The Record Hall", "her run opens at the Record Hall")
	check(app.story.is_active() and app.story.runner.scene_id == "records.arrive", "and her arrival plays")
	check(app.story.state.flags.get("lead") == "lira", "the story knows its lead")
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(String(cfg.get_value("progress", "lead", "")) == "lira" and String(cfg.get_value("progress", "level", "")) == "record_hall",
		"her run is saved")
	app.queue_free()
	await _frames(2)

func _xaj_run() -> void:
	var app := await _launch()
	app.begin("xaj")
	await _frames(2)
	check(not app.story.muted and app.scene.lead == "xaj", "his story is not muted")
	check(app.scene.world.level.name == "The Front Gate", "his run opens at the Front Gate")
	check(app.story.is_active() and app.story.runner.scene_id == "gate.arrive", "and his arrival plays")
	check(app.story.state.flags.get("lead") == "xaj", "the story knows its lead")
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(String(cfg.get_value("progress", "lead", "")) == "xaj" and String(cfg.get_value("progress", "level", "")) == "front_gate",
		"his run is saved")
	# The gate behind him is sealed: nothing opens it, so it shows no lamps and not a puzzle gate's colour.
	var lv: Level = app.scene.world.level
	check(lv.gates.size() == 1 and GameScene.is_sealed(lv.gates[0], lv), "the Front Gate's gate is sealed")
	check((app.scene.gate_lamps.get(lv.gates[0].id, [null]) as Array).is_empty(), "and draws no lamps")
	var locks := Level.load_id("lock_works")
	check(locks.gates.all(func(g: Level.Gate) -> bool: return not GameScene.is_sealed(g, locks)), "a puzzle gate is not sealed")
	app.queue_free()
	await _frames(2)

## New Game (DEC-026): every faction opens a hero pick: the Dawnfaith with Seraphine, Valen and Lira, the Foundry with
## Caelen then Elyra (DEC-029), the Lantern Cities with Nimue then Xaj (DEC-035).
func _hero_pick() -> void:
	var app := await _launch()
	var texts := func() -> Array:
		return app.menus.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	var portraits := func() -> int:
		return app.menus.find_children("*", "TextureRect", true, false).size()
	app.new_game()
	await _frames(2)
	check(portraits.call() == 7, "the faction pick shows seven heroes on three cards (%d)" % portraits.call())
	check(texts.call().has("Caelen · Elyra") and texts.call().count("Two ways in. Choose your hero next.") == 2,
		"the Foundry card names both heroes")
	check(texts.call().has("Nimue · Xaj") and not texts.call().has("THE SMUGGLER"),
		"the Lantern Cities card names both heroes, not Nimue's card (DEC-035)")
	check(texts.call().has("Seraphine · Valen · Lira") and texts.call().has("Three ways in. Choose your hero next."),
		"the Dawnfaith card names all three heroes (DEC-033)")
	app.pick_faction("dawnfaith")
	await _frames(2)
	check(app.screen == GameApp.Screen.HERO_PICK and app.picked_faction == "dawnfaith", "the Dawnfaith opens the hero pick")
	check(portraits.call() == 3, "three heroes to choose from")
	var t: Array = texts.call()
	check(t.has("CHOOSE A HERO") and t.find("Seraphine") >= 0 and t.find("Seraphine") < t.find("Valen")
		and t.find("Valen") < t.find("Lira"), "Seraphine, then Valen, then Lira")
	check(t.has("THE SCHOLAR") and t.has("“Faith without understanding is just fear.”")
		and t.has("Read what the Foundry wrote down. Understand the dark before praying over it."), "Lira's card")
	check(t.has("THE PALADIN") and t.has("“As long as one light still burns, we fight.”")
		and t.has("Go in through the breach. Break the machines where they're made."), "Valen's card")
	(app.menus._keys[KEY_ESCAPE] as Callable).call()
	await _frames(2)
	check(app.screen == GameApp.Screen.FACTION_PICK, "Escape goes back to the faction pick")
	app.pick_faction("dawnfaith")
	await _frames(2)
	check(texts.call().has("Back"), "the hero pick has a Back button (it shares Escape's action)")
	(app.menus._keys[KEY_2] as Callable).call()
	await _frames(2)
	check(app.screen == GameApp.Screen.PLAYING and app.scene.lead == "valen" and app.scene.world.level.name == "The Breach",
		"2 chooses Valen, at the Breach")
	app.new_game()
	await _frames(2)
	app.pick_faction("dawnfaith")
	await _frames(2)
	(app.menus._keys[KEY_1] as Callable).call()
	await _frames(2)
	check(app.scene.lead == "seraphine" and app.scene.world.level.name == "The Sun Gauges", "1 chooses Seraphine, at the Sun Gauges")
	app.new_game()
	await _frames(2)
	app.pick_faction("dawnfaith")
	await _frames(2)
	(app.menus._keys[KEY_3] as Callable).call()
	await _frames(2)
	check(app.screen == GameApp.Screen.PLAYING and app.scene.lead == "lira" and app.scene.world.level.name == "The Record Hall",
		"3 chooses Lira, at the Record Hall")
	for pair: Array in [[KEY_1, "caelen", "Awakening"], [KEY_2, "elyra", "The Repair Bay"]]:
		app.new_game()
		await _frames(2)
		(app.menus._keys[KEY_1] as Callable).call()
		await _frames(2)
		check(app.screen == GameApp.Screen.HERO_PICK and app.picked_faction == "foundry", "1 on the faction pick opens the Foundry's hero pick")
		var f: Array = texts.call()
		check(portraits.call() == 2 and f.find("Caelen") >= 0 and f.find("Caelen") < f.find("Elyra"), "Caelen, then Elyra")
		check(f.has("THE ENGINEER") and f.has("“There's always another way.”")
			and f.has("Bring the defector unit in for correction. Not for scrap."), "Elyra's card")
		(app.menus._keys[pair[0]] as Callable).call()
		await _frames(2)
		check(app.screen == GameApp.Screen.PLAYING and app.scene.lead == pair[1] and app.scene.world.level.name == pair[2],
			"the Foundry's hero pick starts %s at %s" % [pair[1], pair[2]])
	app.new_game()
	await _frames(2)
	(app.menus._keys[KEY_3] as Callable).call()
	await _frames(2)
	check(app.screen == GameApp.Screen.HERO_PICK and app.picked_faction == "lanternCities",
		"3 on the faction pick opens the Lantern Cities' hero pick")
	var lc: Array = texts.call()
	check(portraits.call() == 2 and lc.find("Nimue") >= 0 and lc.find("Nimue") < lc.find("Xaj"), "Nimue, then Xaj")
	check(lc.has("THE BROKER") and lc.has("“Everything has a price. Even hope.”")
		and lc.has("Walk in the Foundry's front gate. Find out what the dark is worth before anyone else does."), "Xaj's card")
	check(lc.has("THE SMUGGLER") and lc.has("“The night hides more than you think.”")
		and lc.has("Slip in by the undercroft and bring your runners home."), "Nimue's card is unchanged")
	(app.menus._keys[KEY_ESCAPE] as Callable).call()
	await _frames(2)
	check(app.screen == GameApp.Screen.FACTION_PICK, "Escape goes back from the Lantern Cities' hero pick")
	for pair: Array in [[KEY_1, "nimue", "The Undercroft"], [KEY_2, "xaj", "The Front Gate"]]:
		app.new_game()
		await _frames(2)
		app.pick_faction("lanternCities")
		await _frames(2)
		(app.menus._keys[pair[0]] as Callable).call()
		await _frames(2)
		check(app.screen == GameApp.Screen.PLAYING and app.scene.lead == pair[1] and app.scene.world.level.name == pair[2],
			"the Lantern Cities' hero pick starts %s at %s" % [pair[1], pair[2]])
	# Left alone, a hero pick stays: nothing chooses for the player.
	for faction: String in ["foundry", "dawnfaith", "lanternCities"]:
		app.new_game()
		await _frames(2)
		app.pick_faction(faction)
		await _frames(300)
		check(app.screen == GameApp.Screen.HERO_PICK and app.picked_faction == faction, "the %s hero pick waits for a choice" % faction)
	# Every hero's special is named beside its star.
	var tuning := Tuning.load_default()
	for s: String in ["caelen", "orion", "seraphine", "nimue", "valen", "elyra", "lira", "xaj"]:
		check(GameScene.special_name(tuning.spec(s).special) != "", "%s's special has a name on screen" % s)
	# Who is speaking can be told by colour: the leads never look like Orion beside them.
	for s: String in ["CAELEN", "SERAPHINE", "NIMUE", "VALEN", "ELYRA", "LIRA", "XAJ"]:
		check(DialogueView.colour_for(s) != DialogueView.colour_for("ORION"), "%s's name is not in Orion's colour" % s)
	app.new_game()
	await _frames(2)
	(app.menus._keys[KEY_2] as Callable).call()
	await _frames(2)
	check(app.screen == GameApp.Screen.HERO_PICK, "2 on the faction pick is still the Dawnfaith")
	app.queue_free()
	await _frames(2)


func _texts(app: GameApp) -> Array:
	return app.menus.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


## Best time, shards and "unbroken" are kept per lead and level, only ever improve, and show on the results and in
## Chapters.
func _records() -> void:
	DirAccess.remove_absolute(SaveDir.path("records.cfg"))
	check(Records.level("caelen", "awakening").is_empty(), "no record before the first clear")
	check(Records.beat("caelen", "awakening", 100.0, 2, false).is_empty(), "a first clear is a record nobody has to beat")
	check(Records.beat("caelen", "awakening", 90.0, 1, true) == ["time", "unbroken"], "a faster, unbroken run beats it")
	var r := Records.level("caelen", "awakening")
	check(r.time == 90.0 and r.found == 2 and r.unbroken, "the best of each is kept: %s" % r)
	check(Records.beat("caelen", "awakening", 95.0, 2, false).is_empty() and Records.level("caelen", "awakening").time == 90.0,
		"a worse run changes nothing")
	check(Records.level("elyra", "awakening").is_empty(), "each lead has their own")
	# A file someone edited, or an older one, must not take Chapters down with it.
	for odd: Variant in ["nonsense", {"time": 80.0}, {"time": "x", "found": [], "unbroken": 3}]:
		var cfg := ConfigFile.new()
		cfg.set_value("caelen", "awakening", odd)
		cfg.set_value("last_stand", "caelen", "far")
		cfg.save(SaveDir.path("records.cfg"))
		var o := Records.level("caelen", "awakening")
		check(o.is_empty() or (o.time is float and o.found is int and o.unbroken is bool), "an odd record reads clean: %s" % o)
		check(Records.stand("caelen") == 0, "and an odd wave as none")
		Records.beat("caelen", "awakening", 70.0, 1, false)
		check(Records.level("caelen", "awakening").time == 70.0, "and is replaced by the next clear")
	DirAccess.remove_absolute(SaveDir.path("records.cfg"))

	var app := await _launch()
	app.begin("caelen")
	await _frames(2)
	app.story.runner = null
	app.scene.level_frames = 60 * 75
	app.scene.kills = 4
	app.scene.world.is_complete = true
	app.scene.world.is_over = true
	app.scene._complete_level()
	app.result = app.scene._level_result()
	app.screen = GameApp.Screen.RESULTS
	await _frames(2)
	check(_texts(app).has("UNBROKEN"), "a level nobody fell in says so")
	check(Records.level("caelen", "awakening").time == 75.0, "the clear is recorded: %s" % Records.level("caelen", "awakening"))
	app.scene.restart_level()
	app.scene.level_frames = 60 * 60
	app.scene._react([{"case": "died", "id": app.scene.world.controlled_id}])
	app.scene._complete_level()
	app.result = app.scene._level_result()
	app.screen = GameApp.Screen.PLAYING
	app.screen = GameApp.Screen.RESULTS
	await _frames(2)
	check(_texts(app).has("NEW BEST") and not _texts(app).has("UNBROKEN"), "a faster clear with a fall: a best time, not unbroken")
	check(not _texts(app).has("DOWNED"), "and no zero beside DOWNED when only one of them fell: %s" % [_texts(app)])
	# A room fought through stays open after a retry from a checkpoint before its end.
	app.screen = GameApp.Screen.PLAYING
	app.scene.restart_level()
	app.scene.world.ambushes_done[0] = true
	app.scene.world.checkpoint_index = 0
	app.scene._restart(false)
	check(app.scene.world.ambushes_done.has(0), "a cleared ambush stays cleared after a retry")
	app.scene.restart_level()
	check(app.scene.world.ambushes_done.is_empty(), "and comes back when the level starts over")
	# Falling in the middle of one skips nothing: it is waiting, and shuts again.
	var room: Level.Ambush = app.scene.world.level.ambushes[0]
	for fall in 2:
		var w := app.scene.world
		w.fighters[w.index_of(w.controlled_id)].pos = Vec2.new((room.x0 + room.x1) / 2.0, room.y)
		for i in 5:
			w.step(InputFrame.neutral())
		check(w.ambush_live() and w.ambushes_done.is_empty(), "shut in, try %d: not done yet" % (fall + 1))
		w.fighters[w.index_of(w.controlled_id)].hp = 0.0
		w.fighters[w.index_of(w.controlled_id)].enter(Fighter.St.DEAD)
		app.scene._restart(false)
		check(app.scene.world.ambushes_done.is_empty(), "falling inside leaves it to be fought")
	app.quit_to_title()
	app.sheet = GameApp.Sheet.CHAPTERS
	await _frames(2)
	check(_texts(app).any(func(t: String) -> bool: return t.begins_with("1:00") and t.ends_with("unbroken")), "Chapters shows the best: %s" % [_texts(app)])
	app.queue_free()
	await _frames(2)


## The Last Stand: from Chapters, as whoever leads; it ends with how far they got and keeps the best.
func _last_stand() -> void:
	var app := await _launch()
	app.begin("xaj")
	app.quit_to_title()
	app.sheet = GameApp.Sheet.CHAPTERS
	await _frames(2)
	check(_texts(app).has("Last Stand"), "Chapters offers the Last Stand")
	app.last_stand()
	await _frames(3)
	check(app.screen == GameApp.Screen.PLAYING and app.scene.mode == GameScene.Mode.STAND and app.scene.world.stand, "it plays")
	check(app.scene.world.controlled().kind == "xaj", "as the lead of the saved run")
	app.scene.world.wave_number = 7
	app.scene._react([{"case": "heroDown"}])
	check(app.scene.hud.message.text.contains("WAVE 7") and Records.stand("xaj") == 7, "it says how far they got, and keeps it: %s" % app.scene.hud.message.text)
	app.scene.world.wave_number = 3
	app.scene._react([{"case": "heroDown"}])
	check(Records.stand("xaj") == 7 and app.scene.hud.message.text.contains("BEST 7"), "a shorter stand does not replace the best")
	app.scene._restart(false)
	await _frames(2)
	check(app.scene.mode == GameScene.Mode.STAND and app.scene.world.wave_number <= 1, "trying again starts the stand over")
	app.scene.world.wave_number = 9
	app.scene._react([{"case": "waveStarted", "number": 9}])
	app.quit_to_title()
	check(Records.stand("xaj") == 9, "leaving on your feet keeps the wave you reached")
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path("progress.cfg"))
	check(String(cfg.get_value("progress", "level", "")) == "front_gate", "the saved place is untouched")
	app.queue_free()
	await _frames(2)


## Everything the play layer brings has a figure and a reaction: a whole Still Quarter and Corona Stair ambush, a Last
## Stand wave of each kind, and no event the scene does not know.
func _play_layer_drawn() -> void:
	var app := await _launch()
	app.begin("caelen")
	app.story.muted = true
	for id: String in ["still_quarter", "scaffold_ways", "corona_stair"]:
		app.play_chapter(app.scene._levels.find(id))
		app.story.runner = null
		await _frames(2)
		check(app.scene.world.level.play, "%s is played with its layer" % id)
		var a: Level.Ambush = app.scene.world.level.ambushes[-1]
		var hero: Fighter = app.scene.world.fighters[app.scene.world.index_of(app.scene.world.controlled_id)]
		hero.spec.max_hp = 100000.0
		hero.hp = 100000.0
		hero.pos = Vec2.new((a.x0 + a.x1) / 2.0, a.y)
		var pilot := Autopilot.new(true)
		var walls := false
		for i in 60 * 90:
			app.scene._react(app.scene.world.step(pilot.input_for(app.scene.world)))
			if i % 10 == 0:
				app.scene._draw_frame()
			if app.scene.world.ambush_live():
				walls = walls or app.scene.platform_nodes[app.scene.world.ambush_walls[app.scene.world.ambush_index][0]].visible
			elif walls:
				break
		app.scene._draw_frame()
		check(walls and not app.scene.world.ambush_live(), "%s: the walls showed, and it was fought through" % id)
		check(not app.scene.platform_nodes[app.scene.world.ambush_walls[0][0]].visible, "%s: and went" % id)
	for kind: String in ["standIn", "scaffoldCrawler"]:
		var n := FighterNode.new(kind)
		check(n.has_method("_build_" + kind.to_snake_case()) and n.eye != null, "%s has its own figure" % kind)
		n.free()
	check(app.scene.unhandled.is_empty(), "no event without a reaction: %s" % [app.scene.unhandled])
	app.queue_free()
	await _frames(2)


## A waking boss's tip is not shown twice: Orion says it in the scene, and the hint comes only when the scene does not.
## Nothing along the top of the screen covers anything else, from an iPhone SE to a big phone.
func _hud_fits() -> void:
	var tips: Array = ["A/D move   Space jump   J attack   K dodge   I special   L switch   R restart   Esc pause",
		"Reach the gate.  Dodge passes through arcs.  ⇄ switches hero."]
	for screen: Array in [[Vector2(715, 402), Rect2()], [Vector2(874, 402), Rect2(62, 0, 62, 21)], [Vector2(932, 430), Rect2(59, 0, 59, 21)]]:
		var hud := Hud.new()
		hud.set_heroes(["SERAPHINE", 1.0], ["ORION", 1.0])
		hud.set_status("THE DROWNED APPROACH   ◆ 0/4")
		hud.set_boss(["THE SWORN SHIELD   OPEN", 1.0, false], [1.0, false])
		hud.layout(screen[0], screen[1])
		var bar := hud.boss_back.position.x - 160.0 * hud.boss_back.scale.x
		check(bar >= hud.bar_back.position.x + 190.0 + 8.0, "%s: the boss bar clears the health bar" % screen[0])
		check(hud.boss_back.position.x + 160.0 * hud.boss_back.scale.x <= hud.pause_button.position.x - 17.0 - 8.0, "%s: and the pause button" % screen[0])
		check(hud.boss_back.scale.x >= 0.6 and hud.twin_back.scale.x == hud.boss_back.scale.x, "%s: and is still a bar" % screen[0])
		for tip: String in tips:
			hud.show_hint(tip)
			var h := hud.hint.bounds()
			check(h.position.x >= 8.0 and h.end.x <= screen[0].x - 8.0, "%s: the hint fits the screen" % screen[0])
			for l: SkLabel in [hud.hero_name, hud.status, hud.boss_name, hud.special, hud.partner_name]:
				check(not h.intersects(l.bounds()), "%s: the hint is clear of %s" % [screen[0], l.text])
		hud.free()


func _boss_tip_once() -> void:
	var app := await _launch()
	app.begin("caelen")
	app.play_chapter(app.scene._levels.find("masons_span"))
	app.story.runner = null
	await _frames(2)
	var woke := [{"case": "woke", "id": app.scene.world.boss_id}, {"case": "scene", "id": "mason.wake"}]
	app.scene._react(woke)
	check(app.story.is_active() and app.scene.hud.hint.alpha == 0.0, "the scene gives the tip, so the hint does not")
	while app.story.is_active():
		app.story.advance()
	app.scene._react(woke)
	check(not app.story.is_active() and app.scene.hud.hint.alpha == 1.0, "on a retry the scene has been seen, and the hint gives it")
	app.queue_free()
	await _frames(2)
