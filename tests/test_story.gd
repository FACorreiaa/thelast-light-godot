extends SceneTree
## Replays tests/golden/story.json (oracle story): every scene under several starting flags and choice
## policies. The GDScript Story runner must show the same lines and choices and end in the same state.


func _init() -> void:
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/golden/story.json"))
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	var ids: Array = index.chapters.map(func(c: Dictionary) -> String: return c.id)
	var lib := Story.Library.load_chapters(ids)
	var bad := 0
	var problems := lib.problems()
	if problems != Array(golden.problems, TYPE_STRING, "", null):
		print("problems differ: ", problems, " want ", golden.problems)
		bad += 1
	for run: Dictionary in golden.runs:
		var start := Story.State.from_json({"flags": run.startFlags})
		var r := Story.Runner.start(run.scene, lib, start)
		var steps: Array = []
		var n := 0
		while r != null and not r.is_finished() and n < 200:
			var offered := r.choices()
			var texts: Array = offered.map(func(c: Dictionary) -> String: return c.text)
			steps.append("%s|%s|%s" % [r.line.speaker, r.line.text, "/".join(PackedStringArray(texts))])
			if offered.is_empty():
				r.advance()
			else:
				r.choose((n + int(run.policy)) % offered.size())
			n += 1
		var got := r.state.to_json() if r != null else {}
		if steps != run.steps or got.get("flags") != run.flags or got.get("seen") != run.seen:
			if bad < 5:
				print("MISMATCH %s start %d policy %d" % [run.scene, run.start, run.policy])
			bad += 1
	bad += _port_scenes(lib, index)
	print("story: %d runs, %d mismatched" % [golden.runs.size(), bad])
	quit(1 if bad > 0 else 0)


## The port's own scenes (Chapter 4, DEC-020 and DEC-021), which have no Swift golden: every scene a level triggers exists, and
## each lead and Orion choice sees exactly its approved lines, in order, and nothing meant for another lead.
func _port_scenes(lib: Story.Library, index: Dictionary) -> int:
	var bad := 0
	for c: Dictionary in index.chapters:
		for lead: String in c.route:
			for id: String in c.route[lead]:
				for t: Level.SceneTrigger in Level.load_id(id).scenes:
					if not lib.scenes.has(t.scene):
						print("MISSING scene %s, triggered by %s" % [t.scene, id])
						bad += 1
	var first := {
		"caelen": "CAELEN|They never finished it. Something is still building.",
		"seraphine": "SERAPHINE|The sky is darker over it. Even the corona looks tired.",
		"nimue": "NIMUE|A whole city under the water, and they built on top of it.",
	}
	var answer := {
		"caelen": "CAELEN|Maybe the light is going. That was never yours to decide for us.",
		"seraphine": "SERAPHINE|The Oracle wanted everyone still. So do you. Neither of you asked.",
		"nimue": "NIMUE|You put a price on everyone and never asked if they'd sell.",
	}
	var orion := {
		"trusted": "ORION|I cannot tell you it is wrong. I can tell you it never asked.",
		"watched": "ORION|It is certain. I told you to watch the certain ones.",
	}
	var epilogue := {
		"caelen": ["CAELEN|The Foundry measured the light for years. Now they'll hear what was being built while they counted.",
			"ORION|I will walk beside you, as far as they let me.", "ORION|I will walk where you can see me. That has not changed."],
		"seraphine": ["SERAPHINE|Home, with a Foundry machine beside me and the old records in my bag. Let them sing or not.",
			"ORION|If they do not open the doors, I will wait outside with you.", "ORION|Keep watching me. They will be watching both of us."],
		"nimue": ["NIMUE|Pass it down every route: the way is open. Another road nobody charges for.",
			"ORION|Then someone should walk it first. I can.", "ORION|Send me down it first, if you still want to watch."],
	}
	for c: Dictionary in index.chapters:
		if c.has("epilogue") and not lib.scenes.has(c.epilogue):
			print("MISSING epilogue %s of %s" % [c.epilogue, c.id])
			bad += 1
	var voice := [
		"VOICE|You have stopped the work. You have not stopped the reason for it.",
		"VOICE|Every living thing burns a little of the light that is left. Mine do not.",
		"VOICE|Look at the sun. Then tell me I am wrong.",
	]
	for lead: String in first:
		for choice: String in orion:
			var flags := {"lead": lead, "orion": choice}
			var e: Array = epilogue[lead]
			var want := {"approach.arrive": [first[lead]], "heart.end": voice + [answer[lead], orion[choice]],
				"engine.epilogue": [e[0], e[1] if choice == "trusted" else e[2]]}
			for scene: String in want:
				var got := _lines(lib, scene, flags)
				if got != want[scene]:
					print("MISMATCH %s for %s: %s" % [scene, flags, got])
					bad += 1
	return bad + _valen_scenes(lib)


## Valen's lines in the 22 shared scenes (DEC-026), each followed by the scene's shared tail for both Orion choices, and
## never a line meant for another lead.
func _valen_scenes(lib: Story.Library) -> int:
	var tw := func(t: String, w: String) -> Dictionary: return {"trusted": t, "watched": w}
	var warden: Dictionary = tw.call("ORION|The Line Warden. Its guard faces forward and it turns slowly. I will hold its eye. Go round.",
		"ORION|The Line Warden. You wanted me in front, so I will stand where it looks. Get behind it.")
	var protocol: Dictionary = tw.call("ORION|You kept me beside you to the end. I would like to keep walking, if you will have me.",
		"ORION|You can stop watching me now. Or keep watching. I would understand either.")
	var vault: Dictionary = tw.call("ORION|He bought and sold. Someone was always buying from the other side.",
		"ORION|Someone was always buying from the other side. You will want to watch me read these.")
	var lamp: Dictionary = tw.call("ORION|Nothing touches him in the dark. Strike a lamp to light it, and hit him while he stands in it. I will drive him toward the light.",
		"ORION|Nothing touches him in the dark. Light a lamp near him and strike before he puts it out. Every lamp burns down.")
	var sworn: Dictionary = tw.call("ORION|If one falls alone, the other raises it. Wear them down evenly, and bring them down together.",
		"ORION|If one falls alone, the other raises it. They must fall within moments of each other.")
	var oracle: Dictionary = tw.call("ORION|She was sure. Being sure is not the same as being right.",
		"ORION|You watch me for lies. Watch the certain ones too.")
	var heart: Dictionary = tw.call("ORION|I cannot tell you it is wrong. I can tell you it never asked.",
		"ORION|It is certain. I told you to watch the certain ones.")
	var epilogue: Dictionary = tw.call("ORION|Ask me first. I know most of them.", "ORION|Ask, then strike. That is already more than you gave me.")
	var road := "ORION|These ones believe. Hurting them will not make them stop. It makes them faster."
	var want := {
		"hall.enter": [["VALEN|I've broken them one at a time on the roads. Here they stand in rows."], {}],
		"locks.arrive": [["VALEN|Every door here waits to be told to open. Like everything the Foundry made."], {}],
		"warden.wake": [["VALEN|A guard that only faces forward. I know how to stand like that."], warden],
		"protocol.end": [["VALEN|It gave the orders, and the machines obeyed. I know what that looks like now."], protocol],
		"market.arrive": [["VALEN|Lamps on every stall, and children selling them.",
			"ORION|You watch the children. I will watch the crowd."], {}],
		"market.ratborn": [["VALEN|Ratborn. Hungry, not wicked. I'll strike to stop them, nothing more."], {}],
		"canal.arrive": [["VALEN|A price on every gate. Light, water, passage. Is anything here free?"], {}],
		"roofs.arrive": [["ORION|Night Weavers keep these roofs. If you see two of one, one of them is not there.",
			"VALEN|Then I strike the one that's real."], {}],
		"docks.arrive": [["VALEN|Foundry crates. Whoever buys from the machines is no better than they are."], {}],
		"vault.wake": [["CINDER KING|A Dawnfaith blade, walking with a Foundry machine. Now I've seen everything for sale.",
			"VALEN|Not everything.", "CINDER KING|Everything has a price. Even light. Especially light."], {}],
		"vault.end": [["VALEN|Our seal, in the same book as the Foundry's. I don't know what to do with that."], vault],
		"lamp.wake": [["LAMPLIGHTER|Light costs. This row hasn't paid.",
			"VALEN|One man putting out the lights while people watch from their doors. Not while I stand here."], lamp],
		"road.arrive": [["VALEN|Dawnfaith land, and a Foundry machine at my side. Stay behind me, Orion.", road], {}],
		"bells.arrive": [["VALEN|The hour bells. I've never heard them silent."], {}],
		"cloister.arrive": [["VALEN|They light every wall in here, and leave the road outside dark."], {}],
		"sworn.wake": [["SWORN SHIELD|We swore it together.", "SWORN SPEAR|We keep it together.",
			"VALEN|They'll keep that oath to their last breath. Someone should ask who it still protects."], sworn],
		"stair.arrive": [["VALEN|A long climb, and no cover. Stay behind me."], {}],
		"oracle.wake": [["VALEN|You watched every step we took. Then you saw what walks beside me.",
			"LAST ORACLE|I have seen how this ends. The light goes out, and everyone is finally still.",
			"LAST ORACLE|I will not stop it. I will only make it gentle."], {}],
		"oracle.end": [["VALEN|She called it gentle. Nothing that makes everyone still is gentle."], oracle],
		"approach.arrive": [["VALEN|Machines building over a drowned city. Everything I ever hunted, in one place."], {}],
		"heart.end": [["VOICE|You have stopped the work. You have not stopped the reason for it.",
			"VOICE|Every living thing burns a little of the light that is left. Mine do not.",
			"VOICE|Look at the sun. Then tell me I am wrong.",
			"VALEN|I've broken machines all my life. The one beside me learned to stand in front of people. Yours never did."], heart],
		"engine.epilogue": [["VALEN|There are still machines on the roads. From now on I ask what they're guarding before I break them."], epilogue],
	}
	var bad := _breach(lib)
	if want.size() != 22:
		print("MISMATCH Valen's table has %d scenes, not 22" % want.size())
		bad += 1
	for scene: String in want:
		for choice: String in ["trusted", "watched"]:
			var lines: Array = (want[scene][0] as Array).duplicate()
			var tail: Dictionary = want[scene][1]
			if tail.has(choice):
				lines.append(tail[choice])
			var got := _lines(lib, scene, {"lead": "valen", "orion": choice})
			if got != lines:
				print("MISMATCH Valen %s (%s): %s" % [scene, choice, got])
				bad += 1
			for l: String in got:
				if l.begins_with("CAELEN|") or l.begins_with("SERAPHINE|") or l.begins_with("NIMUE|"):
					print("MISMATCH Valen %s shows another lead's line: %s" % [scene, l])
					bad += 1
	return bad


func _lines(lib: Story.Library, scene: String, flags: Dictionary) -> Array:
	var r := Story.Runner.start(scene, lib, Story.State.from_json({"flags": flags}))
	var out: Array = []
	while r != null and not r.is_finished() and out.size() < 50:
		out.append("%s|%s" % [r.line.speaker, r.line.text])
		r.advance()
	return out


## His opening (DEC-026): the arrival, then Orion after taking the blow, ending on the usual choice.
func _breach(lib: Story.Library) -> int:
	var bad := 0
	var arrive := _lines(lib, "breach.arrive", {"lead": "valen"})
	if arrive != ["VALEN|Every machine I've broken walked out of this place.", "VALEN|Tonight I go in after the rest."]:
		print("MISMATCH breach.arrive: %s" % [arrive])
		bad += 1
	var head := ["ORION|Are you hurt? It was aiming for your back.", "VALEN|You stood in front of its blow. Machines don't do that.",
		"ORION|I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.|Walk beside me. For now./Walk ahead. My blade stays drawn."]
	var after := {0: ["trusted", ["ORION|Beside. Then you should know I cannot lie, not even to be kind.", "VALEN|Good. Don't start."]],
		1: ["watched", ["ORION|Drawn, then. In your place, I would not lower it either."]]}
	for pick: int in after:
		var r := Story.Runner.start("breach.orion", lib, Story.State.from_json({"flags": {"lead": "valen"}}))
		var got: Array = []
		while r != null and not r.is_finished() and got.size() < 20:
			var offered := r.choices()
			var line := "%s|%s" % [r.line.speaker, r.line.text]
			if offered.is_empty():
				got.append(line)
				r.advance()
			else:
				got.append(line + "|" + "/".join(PackedStringArray(offered.map(func(c: Dictionary) -> String: return c.text))))
				r.choose(pick)
		var want: Array = head + after[pick][1]
		if got != want or r == null or r.state.flags.get("orion") != after[pick][0]:
			print("MISMATCH breach.orion pick %d: %s" % [pick, got])
			bad += 1
	return bad
