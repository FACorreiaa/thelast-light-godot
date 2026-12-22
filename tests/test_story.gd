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


## The port's own scenes (Chapter 4 and the play layer's, DEC-020 and DEC-021), which have no Swift golden: every scene a level triggers exists, and
## each lead and Orion choice sees exactly its approved lines, in order, and nothing meant for another lead.
func _port_scenes(lib: Story.Library, index: Dictionary) -> int:
	var bad := 0
	for c: Dictionary in index.chapters:
		for lead: String in c.route:
			for id: String in c.route[lead]:
				for t: Level.SceneTrigger in Level.load_play(id).scenes:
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
	return bad + _valen_scenes(lib) + _elyra_scenes(lib) + _lira_scenes(lib) + _xaj_scenes(lib) + _chapter4_scenes(lib)


## What Orion adds in a shared scene after the lead's line, by the trust choice. The same for every lead.
const WARDEN := {"trusted": "ORION|The Line Warden. Its guard faces forward and it turns slowly. I will hold its eye. Go round.",
	"watched": "ORION|The Line Warden. You wanted me in front, so I will stand where it looks. Get behind it."}
const PROTOCOL := {"trusted": "ORION|You kept me beside you to the end. I would like to keep walking, if you will have me.",
	"watched": "ORION|You can stop watching me now. Or keep watching. I would understand either."}
const VAULT := {"trusted": "ORION|He bought and sold. Someone was always buying from the other side.",
	"watched": "ORION|Someone was always buying from the other side. You will want to watch me read these."}
const LAMP := {"trusted": "ORION|Nothing touches him in the dark. Strike a lamp to light it, and hit him while he stands in it. I will drive him toward the light.",
	"watched": "ORION|Nothing touches him in the dark. Light a lamp near him and strike before he puts it out. Every lamp burns down."}
const SWORN := {"trusted": "ORION|If one falls alone, the other raises it. Wear them down evenly, and bring them down together.",
	"watched": "ORION|If one falls alone, the other raises it. They must fall within moments of each other."}
const ORACLE := {"trusted": "ORION|She was sure. Being sure is not the same as being right.",
	"watched": "ORION|You watch me for lies. Watch the certain ones too."}
const HEART := {"trusted": "ORION|I cannot tell you it is wrong. I can tell you it never asked.",
	"watched": "ORION|It is certain. I told you to watch the certain ones."}
const ROAD := "ORION|These ones believe. Hurting them will not make them stop. It makes them faster."

## Chapter 4's six scenes (DEC-037): each lead's line, by scene.
const LEADS4 := {
	"yard.arrive": {
		"caelen": "CAELEN|An open yard, and nothing in it moves. I'd feel better if something did.",
		"seraphine": "SERAPHINE|I expected smoke and noise. It's quiet. Somehow that's worse.",
		"valen": "VALEN|Every wall here is theirs. On the roads I at least knew which way to face.",
		"elyra": "ELYRA|I've crossed this yard a thousand times. I never looked over my shoulder before.",
		"lira": "LIRA|Numbers painted on everything, even the ground. They've filed the floor.",
		"xaj": "XAJ|No one's stopped us to ask our business. Somebody is very sure of this yard.",
		"nimue": "NIMUE|Too much open ground. My runners would keep to the wall.",
	},
	"still.shapes": {
		"caelen": "CAELEN|They looked like people. They even stood like people.",
		"seraphine": "SERAPHINE|I lowered my voice for them. I knew what they were, and I still did it.",
		"valen": "VALEN|I nearly wished one good evening.",
		"elyra": "ELYRA|The height, the walk, the stoop. All of that was copied from someone.",
		"lira": "LIRA|They keep somebody's habits. I'd want to know whose.",
		"xaj": "XAJ|I've been sold fakes before. Never a whole street of them.",
		"nimue": "NIMUE|I nodded to one. Habit. It never nodded back.",
	},
	"scaffold.arrive": {
		"caelen": "CAELEN|Machines on every beam, and not one of them looks down.",
		"seraphine": "SERAPHINE|They're building toward the dark. Not one of them looks up at the sun.",
		"valen": "VALEN|Builders and guards on one frame. I'll break the ones that swing first.",
		"elyra": "ELYRA|No foreman, no shifts, no rest. Whoever set this work never meant it to stop.",
		"lira": "LIRA|No plans on any wall. They don't need to read what they're building.",
		"xaj": "XAJ|All this labour and nobody getting paid. I can't decide if that's genius or theft.",
		"nimue": "NIMUE|Guards on a frame nobody would climb. So there's something up there.",
	},
	"still.arrive": {
		"caelen": "CAELEN|Doors, windows, a whole street. Nobody living in any of it.",
		"seraphine": "SERAPHINE|It's so quiet. Even an empty chapel makes a sound.",
		"valen": "VALEN|I came too late for this one. Whatever happened here is done.",
		"elyra": "ELYRA|Everything here still runs. It's been kept up. By whom?",
		"lira": "LIRA|A whole quarter, and nothing written anywhere. As if no one lived here at all.",
		"xaj": "XAJ|A city quarter with nothing for sale. That's how I know something's wrong.",
		"nimue": "NIMUE|I've run through emptied streets. Never one this clean.",
	},
	"mason.wake": {
		"caelen": "CAELEN|He's still building. Even now.",
		"seraphine": "SERAPHINE|He won't stop building, even to fight us.",
		"valen": "VALEN|A builder with a hammer. Stay behind me, Orion.",
		"elyra": "ELYRA|A builder's hammer on a fighting frame. I'd love to see how that joint is cut.",
		"lira": "LIRA|He doesn't read the plans. He is the plans.",
		"xaj": "XAJ|He won't trade, he won't stop, and he's standing on the only way across.",
		"nimue": "NIMUE|One bridge, one keeper. Runners would go round. Not up here.",
	},
	"mason.end": {
		"caelen": "CAELEN|You could have kept that to yourself.",
		"seraphine": "SERAPHINE|You could have stayed silent. You chose not to.",
		"valen": "VALEN|Then you've stood on both sides of people. I know which side I'm walking with.",
		"elyra": "ELYRA|Correction. I never asked what they meant to correct. I'm asking now.",
		"lira": "LIRA|Say it again, slowly. I'm writing it down. It should be written down.",
		"xaj": "XAJ|You just handed me that for nothing. Nobody does that.",
		"nimue": "NIMUE|Don't tell me any more. Not yet. Walk.",
	},
	"corona.arrive": {
		"caelen": "CAELEN|The last climb. The light's thin up here.",
		"seraphine": "SERAPHINE|Even the corona looks thin up here. We climb by it anyway.",
		"valen": "VALEN|No more streets, no more doors. Just up. Good.",
		"elyra": "ELYRA|Ferries in the light, ferries in the dark. Someone thought about timing.",
		"lira": "LIRA|No one ever wrote this stair down. I'd remember.",
		"xaj": "XAJ|Whatever's up there never sent anyone a bill. I'd like a word.",
		"nimue": "NIMUE|Highest run I've ever made. Don't look down.",
	},
	"heart.wake": {
		"caelen": "CAELEN|No face. Nothing to look at. Just the work.",
		"seraphine": "SERAPHINE|No face, no voice. It doesn't even need to be seen.",
		"valen": "VALEN|Nothing to shout at, nothing to warn. Just a heart. Stand behind me.",
		"elyra": "ELYRA|If anything here runs the rest, it's this.",
		"lira": "LIRA|No name on it anywhere. It never needed one.",
		"xaj": "XAJ|No face, no offer, no counter. Worst table I ever sat at. Fine.",
		"nimue": "NIMUE|Every road we took ends here. Let's make it the last toll.",
	},
}
## Orion's line in each: "any" (everyone sees it) or by the trust choice.
const ORION4 := {
	"yard.arrive": {
		"trusted": "ORION|Further in, the yard will shut around us. Stay beside me until it opens.",
		"watched": "ORION|Further in, the yard will shut around us. I will stand in front until it opens.",
		"neutral": "ORION|Further in, the yard will shut around us. It opens when nothing is left to hold it.",
	},
	"still.shapes": {"any": "ORION|Someone lived here, and stood like that. I do not know what became of them."},
	"scaffold.arrive": {"any": "ORION|They do not look up from the work. I did not either, once."},
	"still.arrive": {"any": "ORION|I have stood in streets this quiet. I did not think I would again."},
	"mason.wake": {
		"trusted": "ORION|When his hammer strikes the floor, take a ledge. The floor will not reach you there. The hammer will. I am beside you.",
		"watched": "ORION|When his hammer strikes the floor, get onto a ledge. The floor will not reach you there. Watch the hammer, not me.",
		"neutral": "ORION|When his hammer strikes the floor, get onto a ledge. The floor will not reach you there. The hammer will.",
	},
	"mason.end": {
		"trusted": "ORION|You asked me to walk beside you. You should know who you asked.",
		"watched": "ORION|You were right to watch me. Keep watching.",
		"neutral": "ORION|Now you know what walks with you.",
	},
	"corona.arrive": {"any": "ORION|I stopped for a lamp. It was smaller than this."},
	"heart.wake": {
		"trusted": "ORION|I did work like this once. Never again. When the floor erupts, take a ledge. Up close it strikes all around.",
		"watched": "ORION|Watch me now, if you watch me at all. When the floor erupts, take a ledge. Up close it strikes all around.",
		"neutral": "ORION|When the floor erupts, take a ledge. Up close it strikes all around.",
	},
}
## The four lines Orion opens `mason.end` with.
const MASON_END_HEAD := [
	"ORION|He never stopped working. I did.",
	"ORION|I was built for disposal. I was sent to end people.",
	"ORION|I did, many times.",
	"ORION|Then one of them held up a lamp. I do not know why that stopped me. It did.",
]


## Chapter 4's six scenes (DEC-037), for every lead and every trust choice ("" leaves the flag unset, so Orion falls back
## to his neutral line); with no flags at all only Orion speaks. And no line in any chapter is longer than 129
## characters, the longest shipped line (`lamp.wake` trusted).
func _chapter4_scenes(lib: Story.Library) -> int:
	var bad := 0
	for scene: String in LEADS4:
		var orion: Dictionary = ORION4[scene]
		var head: Array = MASON_END_HEAD if scene == "mason.end" else []
		# What Orion says of the Stand-ins, before the first of them.
		var tail: Array = ["ORION|Those in the street are not people. Leave them, or strike one and the others will turn."] if scene == "still.arrive" else []
		for lead: String in LEADS4[scene]:
			for choice: String in ["trusted", "watched", ""]:
				var flags := {"lead": lead}
				if choice != "":
					flags["orion"] = choice
				var want: Array = head + [LEADS4[scene][lead], orion.get("any", orion.get(choice, orion.get("neutral")))] + tail
				var got := _lines(lib, scene, flags)
				if got != want:
					print("MISMATCH chapter4 %s %s: %s" % [scene, flags, got])
					bad += 1
		var alone: Array = head + [orion.get("any", orion.get("neutral"))] + tail
		var got_alone := _lines(lib, scene, {})
		if got_alone != alone:
			print("MISMATCH chapter4 %s {}: %s" % [scene, got_alone])
			bad += 1
	for scene: String in lib.scenes:
		var lines: Dictionary = lib.scenes[scene].lines
		for key: String in lines:
			var n := String(lines[key].text).length()
			if n > 129:
				print("TOO LONG %s.%s (%d)" % [scene, key, n])
				bad += 1
	return bad


## Valen's lines in the 22 shared scenes (DEC-026), each followed by the scene's shared tail for both Orion choices, and
## never a line meant for another lead.
func _valen_scenes(lib: Story.Library) -> int:
	var epilogue := {"trusted": "ORION|Ask me first. I know most of them.", "watched": "ORION|Ask, then strike. That is already more than you gave me."}
	var want := {
		"hall.enter": [["VALEN|I've broken them one at a time on the roads. Here they stand in rows."], {}],
		"locks.arrive": [["VALEN|Every door here waits to be told to open. Like everything the Foundry made."], {}],
		"warden.wake": [["VALEN|A guard that only faces forward. I know how to stand like that."], WARDEN],
		"protocol.end": [["VALEN|It gave the orders, and the machines obeyed. I know what that looks like now."], PROTOCOL],
		"market.arrive": [["VALEN|Lamps on every stall, and children selling them.",
			"ORION|You watch the children. I will watch the crowd."], {}],
		"market.ratborn": [["VALEN|Ratborn. Hungry, not wicked. I'll strike to stop them, nothing more."], {}],
		"canal.arrive": [["VALEN|A price on every gate. Light, water, passage. Is anything here free?"], {}],
		"roofs.arrive": [["ORION|Night Weavers keep these roofs. If you see two of one, one of them is not there.",
			"VALEN|Then I strike the one that's real."], {}],
		"docks.arrive": [["VALEN|Foundry crates. Whoever buys from the machines is no better than they are."], {}],
		"vault.wake": [["CINDER KING|A Dawnfaith blade, walking with a Foundry machine. Now I've seen everything for sale.",
			"VALEN|Not everything.", "CINDER KING|Everything has a price. Even light. Especially light."], {}],
		"vault.end": [["VALEN|Our seal, in the same book as the Foundry's. I don't know what to do with that."], VAULT],
		"lamp.wake": [["LAMPLIGHTER|Light costs. This row hasn't paid.",
			"VALEN|One man putting out the lights while people watch from their doors. Not while I stand here."], LAMP],
		"road.arrive": [["VALEN|Dawnfaith land, and a Foundry machine at my side. Stay behind me, Orion.", ROAD], {}],
		"bells.arrive": [["VALEN|The hour bells. I've never heard them silent."], {}],
		"cloister.arrive": [["VALEN|They light every wall in here, and leave the road outside dark."], {}],
		"sworn.wake": [["SWORN SHIELD|We swore it together.", "SWORN SPEAR|We keep it together.",
			"VALEN|They'll keep that oath to their last breath. Someone should ask who it still protects."], SWORN],
		"stair.arrive": [["VALEN|A long climb, and no cover. Stay behind me."], {}],
		"oracle.wake": [["VALEN|You watched every step we took. Then you saw what walks beside me.",
			"LAST ORACLE|I have seen how this ends. The light goes out, and everyone is finally still.",
			"LAST ORACLE|I will not stop it. I will only make it gentle."], {}],
		"oracle.end": [["VALEN|She called it gentle. Nothing that makes everyone still is gentle."], ORACLE],
		"approach.arrive": [["VALEN|Machines building over a drowned city. Everything I ever hunted, in one place."], {}],
		"heart.end": [["VOICE|You have stopped the work. You have not stopped the reason for it.",
			"VOICE|Every living thing burns a little of the light that is left. Mine do not.",
			"VOICE|Look at the sun. Then tell me I am wrong.",
			"VALEN|I've broken machines all my life. The one beside me learned to stand in front of people. Yours never did."], HEART],
		"engine.epilogue": [["VALEN|There are still machines on the roads. From now on I ask what they're guarding before I break them."], epilogue],
	}
	return _breach(lib) + _lead_scenes(lib, "valen", want)


## Elyra's lines in the same 22 scenes (DEC-029).
func _elyra_scenes(lib: Story.Library) -> int:
	var epilogue := {"trusted": "ORION|Then I will stay too. I know what it is to be a machine someone wants to fix.",
		"watched": "ORION|Stay, then. Watch it the way you watched me."}
	var want := {
		"hall.enter": [["ELYRA|The Machine Hall. I've signed off on half these units. Every one passed inspection."], {}],
		"locks.arrive": [["ELYRA|I keep these locks oiled. I never asked what they were keeping in."], {}],
		"warden.wake": [["ELYRA|It's following its last order. That isn't a fault. That's the design."], WARDEN],
		"protocol.end": [["ELYRA|I signed off on its repairs for years. I never once read the rules it judged by."], PROTOCOL],
		"market.arrive": [["ELYRA|Foundry parts on market stalls, and every one still carries its stock mark."], {}],
		"market.ratborn": [["ELYRA|Ratborn. Hungry, that's all. Knock them down and let them run."], {}],
		"canal.arrive": [["ELYRA|A toll on the water. Someone built a system and forgot who it was for."], {}],
		"roofs.arrive": [["ORION|Night Weavers keep these roofs. If you see two of one, one of them is not there.",
			"ELYRA|Then I test both."], {}],
		"docks.arrive": [["ELYRA|Shipping crates under Foundry seals. I've signed manifests like these."], {}],
		"vault.wake": [["CINDER KING|A Foundry engineer. Come to fix my scales?", "ELYRA|I came to see whose goods they weigh.",
			"CINDER KING|Everything has a price. Even light. Especially light."], {}],
		"vault.end": [["ELYRA|Our seal, page after page. I balanced books like these and never asked where the goods went."], VAULT],
		"lamp.wake": [["LAMPLIGHTER|Light costs. This row hasn't paid.",
			"ELYRA|He's putting out the lamps one by one. Someone should ask him why before we stop him."], LAMP],
		"road.arrive": [["ELYRA|Dawnfaith land. They'll see the Foundry's armour before they see me.", ROAD], {}],
		"bells.arrive": [["ELYRA|Silent bells. A broken linkage, probably. Probably."], {}],
		"cloister.arrive": [["ELYRA|Every wall lit by hand. It still runs as tight as anything we build."], {}],
		"sworn.wake": [["SWORN SHIELD|We swore it together.", "SWORN SPEAR|We keep it together.",
			"ELYRA|Two of them, moving as one. Whoever trained them left no room for a second opinion."], SWORN],
		"stair.arrive": [["ELYRA|No lift, no rail. They want you to earn the top."], {}],
		"oracle.wake": [["ELYRA|You saw us coming. Then you know I didn't come to break anything.",
			"LAST ORACLE|I have seen how this ends. The light goes out, and everyone is finally still.",
			"LAST ORACLE|I will not stop it. I will only make it gentle."], {}],
		"oracle.end": [["ELYRA|She was sure there was only one way. I've never once found only one way."], ORACLE],
		"approach.arrive": [["ELYRA|Half-built, and still building. I never saw a work order for any of this."], {}],
		"heart.end": [["VOICE|You have stopped the work. You have not stopped the reason for it.",
			"VOICE|Every living thing burns a little of the light that is left. Mine do not.",
			"VOICE|Look at the sun. Then tell me I am wrong.",
			"ELYRA|Whatever you were built for, I don't believe it had to be this."], HEART],
		"engine.epilogue": [["ELYRA|Everyone wants it broken, or running again. I'm staying until someone understands it first."], epilogue],
	}
	return _repair_bay(lib) + _lead_scenes(lib, "elyra", want)


## Lira's lines in the same 22 scenes (DEC-033).
func _lira_scenes(lib: Story.Library) -> int:
	var epilogue := {"trusted": "ORION|Write that I was there. I cannot lie, so check every line against me.",
		"watched": "ORION|Write down what you saw me do. You watched closely enough."}
	var want := {
		"hall.enter": [["LIRA|Every unit here has a number. Somewhere there's a book that says what each one is for."], {}],
		"locks.arrive": [["LIRA|A lock is only a question with levers. Read it in order."], {}],
		"warden.wake": [["LIRA|It doesn't think. It answers. Watch what it answers to."], WARDEN],
		"protocol.end": [["LIRA|It judged us by rules someone wrote down. I want that page."], PROTOCOL],
		"market.arrive": [["LIRA|We call the Cities godless. I've never found who first wrote that, or why."], {}],
		"market.ratborn": [["LIRA|Ratborn. They're starving. Push them back and let them go."], {}],
		"canal.arrive": [["LIRA|A toll at every gate. Somebody keeps a ledger of all this. I'd like to read it."], {}],
		"roofs.arrive": [["ORION|Night Weavers keep these roofs. If you see two of one, one of them is not there.",
			"LIRA|Then I watch them both until one slips."], {}],
		"docks.arrive": [["LIRA|Every crate on this dock has a label. Labels are records too, if you read them."], {}],
		"vault.wake": [["CINDER KING|A scholar. Come to read my ledgers?", "LIRA|Every page. Then I'll know who paid.",
			"CINDER KING|Everything has a price. Even light. Especially light."], {}],
		"vault.end": [["LIRA|Our seal, in his ledgers. I'm copying every page, before anyone decides what they mean."], VAULT],
		"lamp.wake": [["LAMPLIGHTER|Light costs. This row hasn't paid.",
			"LIRA|He goes lamp by lamp, as if he's reading them off a list."], LAMP],
		"road.arrive": [["LIRA|Dawnfaith land. I went in for records, and I'm coming back with a Foundry machine.", ROAD], {}],
		"bells.arrive": [["LIRA|The hour bells. I've read of them ringing through floods and fires. Never of this."], {}],
		"cloister.arrive": [["LIRA|Every lamp here is lit with a prayer. I always wanted to know which part does the lighting."], {}],
		"sworn.wake": [["SWORN SHIELD|We swore it together.", "SWORN SPEAR|We keep it together.",
			"LIRA|Ask them what the oath says, word for word. I doubt they know."], SWORN],
		"stair.arrive": [["LIRA|The Choir Stair. Every hymn I know was sung on these steps once."], {}],
		"oracle.wake": [["LIRA|You've seen how it ends. I've only read how it began. Tell me the middle.",
			"LAST ORACLE|I have seen how this ends. The light goes out, and everyone is finally still.",
			"LAST ORACLE|I will not stop it. I will only make it gentle."], {}],
		"oracle.end": [["LIRA|She was certain, and she was afraid. I've never found one without the other."], ORACLE],
		"approach.arrive": [["LIRA|Half-built, over a drowned city. No record I've read mentions any of this."], {}],
		"heart.end": [["VOICE|You have stopped the work. You have not stopped the reason for it.",
			"VOICE|Every living thing burns a little of the light that is left. Mine do not.",
			"VOICE|Look at the sun. Then tell me I am wrong.",
			"LIRA|You read the sun and wrote one answer. I've read too much to trust only one."], HEART],
		"engine.epilogue": [["LIRA|I'm writing down what we saw at the Heart. All of it. Let them read it before they pray over it."], epilogue],
	}
	return _record_hall(lib) + _lead_scenes(lib, "lira", want)


## Xaj's lines in the same 22 scenes (DEC-035).
func _xaj_scenes(lib: Story.Library) -> int:
	var epilogue := {"trusted": "ORION|You walked beside me and never sent a bill. I think you have started already.",
		"watched": "ORION|Then give it where you cannot watch what happens next."}
	var want := {
		"hall.enter": [["XAJ|All this metal, standing still. I've never seen so much of anything with nobody haggling over it."], {}],
		"locks.arrive": [["XAJ|Somebody went to a lot of trouble over these doors. Nobody locks up what isn't worth something."], {}],
		"warden.wake": [["XAJ|Nothing gets past that one from the front, and it isn't taking offers. Pity. I had a good one."], WARDEN],
		"protocol.end": [["XAJ|No offer, no counter, just a verdict. I've never trusted anything that won't haggle."], PROTOCOL],
		"market.arrive": [["XAJ|The Ember Market. Smile at everyone, Orion. Smiles are free, and that's why they work."], {}],
		"market.ratborn": [["XAJ|Ratborn. Pay them to leave and they come back hungrier. Drive them off."], {}],
		"canal.arrive": [["XAJ|Cheap enough that you pay, dear enough that you notice. That's a well-set rate."], {}],
		"roofs.arrive": [["ORION|Night Weavers keep these roofs. If you see two of one, one of them is not there.",
			"XAJ|Two for the price of one, and one's a fake. Oldest offer in the market."], {}],
		"docks.arrive": [["XAJ|The Cinder Docks. One man takes a cut of every crate. I'd give a lot to see his books."], {}],
		"vault.wake": [["CINDER KING|You walk in like a man with something to sell. Is it the machine?",
			"XAJ|This one's not for sale. I'm as surprised as you are.",
			"CINDER KING|Everything has a price. Even light. Especially light."], {}],
		"vault.end": [["XAJ|Everyone who sold to him, written down and kept. That isn't a ledger. That's a hold."], VAULT],
		"lamp.wake": [["LAMPLIGHTER|Light costs. This row hasn't paid.",
			"XAJ|No payment, no light, and he collects in person. Clever. I hate it."], LAMP],
		"road.arrive": [["XAJ|Dawnfaith land. Their seal was in his books. Everyone who sells has a shop somewhere.", ROAD], {}],
		"bells.arrive": [["XAJ|Bells that told everyone the hour for nothing. In the Cities, someone would charge you to listen."], {}],
		"cloister.arrive": [["XAJ|Lamps lit, and nobody standing by to charge for them. I don't understand this place."], {}],
		"sworn.wake": [["SWORN SHIELD|We swore it together.", "SWORN SPEAR|We keep it together.",
			"XAJ|An oath with no price in it, and two of them keeping it. I wouldn't know where to open the bidding."], SWORN],
		"stair.arrive": [["XAJ|Not one water-seller the whole way up. Someone's missing a trick."], {}],
		"oracle.wake": [["XAJ|They say you know how it ends. Name your price. I'm serious.",
			"LAST ORACLE|I have seen how this ends. The light goes out, and everyone is finally still.",
			"LAST ORACLE|I will not stop it. I will only make it gentle."], {}],
		"oracle.end": [["XAJ|She offered everyone the end and asked nothing for it. Even I'd have named a price."], ORACLE],
		"approach.arrive": [["XAJ|All this, built over a drowned city. I've priced a lot of things. I couldn't begin to price this."], {}],
		"heart.end": [["VOICE|You have stopped the work. You have not stopped the reason for it.",
			"VOICE|Every living thing burns a little of the light that is left. Mine do not.",
			"VOICE|Look at the sun. Then tell me I am wrong.",
			"XAJ|You've counted what we cost. You never counted what we're worth. I'd fire a clerk for books like that."], HEART],
		"engine.epilogue": [["XAJ|I'm going home to give something away. Don't ask me what. I'm still haggling with myself."], epilogue],
	}
	return _front_gate(lib) + _lead_scenes(lib, "xaj", want)


## Each scene of `want` (scene -> [lines, Orion's line by the trust choice]) shows `lead` exactly those lines for both
## choices, and never a line spoken by another lead.
func _lead_scenes(lib: Story.Library, lead: String, want: Dictionary) -> int:
	var bad := 0
	if want.size() != 22:
		print("MISMATCH %s's table has %d scenes, not 22" % [lead, want.size()])
		bad += 1
	for scene: String in want:
		for choice: String in ["trusted", "watched"]:
			var lines: Array = (want[scene][0] as Array).duplicate()
			var tail: Dictionary = want[scene][1]
			if tail.has(choice):
				lines.append(tail[choice])
			var got := _lines(lib, scene, {"lead": lead, "orion": choice})
			if got != lines:
				print("MISMATCH %s %s (%s): %s" % [lead, scene, choice, got])
				bad += 1
			for l: String in got:
				var by := l.get_slice("|", 0).to_lower()
				if by != lead and by in ["caelen", "seraphine", "nimue", "valen", "elyra", "lira", "xaj"]:
					print("MISMATCH %s %s shows another lead's line: %s" % [lead, scene, l])
					bad += 1
	return bad


func _lines(lib: Story.Library, scene: String, flags: Dictionary) -> Array:
	var r := Story.Runner.start(scene, lib, Story.State.from_json({"flags": flags}))
	var out: Array = []
	while r != null and not r.is_finished() and out.size() < 50:
		out.append("%s|%s" % [r.line.speaker, r.line.text])
		r.advance()
	return out


## Valen's opening (DEC-026): the arrival, then Orion after taking the blow, ending on the usual choice.
func _breach(lib: Story.Library) -> int:
	return _opening(lib, "valen", "breach.arrive",
		["VALEN|Every machine I've broken walked out of this place.", "VALEN|Tonight I go in after the rest."],
		"breach.orion", ["ORION|Are you hurt? It was aiming for your back.", "VALEN|You stood in front of its blow. Machines don't do that.",
		"ORION|I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.|Walk beside me. For now./Walk ahead. My blade stays drawn."],
		["ORION|Beside. Then you should know I cannot lie, not even to be kind.", "VALEN|Good. Don't start."],
		["ORION|Drawn, then. In your place, I would not lower it either."])


## Elyra's (DEC-029): her order, then Orion asking about it, ending on the same choice.
func _repair_bay(lib: Story.Library) -> int:
	return _opening(lib, "elyra", "repair.arrive",
		["ELYRA|Defector unit, last logged in the repair bay. Bring it in for correction.", "ELYRA|Correction, not scrap. Whatever broke in it, I can fix."],
		"repair.orion", ["ORION|You carry an order. Is it for me?", "ELYRA|It is. Correction. Whatever went wrong in you, I can find it.",
		"ORION|Nothing went wrong. I stopped obeying. The way out runs past the Protocol, and I cannot open the last door alone.",
		"ELYRA|Then show me. If you're broken, I'll see it on the way.|Walk beside me. Show me./Walk ahead, where I can check on you."],
		["ORION|Beside. Then you should know I cannot lie, not even to be kind.", "ELYRA|Good. That makes you the easiest unit I've ever inspected."],
		["ORION|Ahead. Check as often as you like. You will find the same thing each time."])


## Lira's (DEC-033): she has come to read, Orion finds her among the shelves, and the same choice.
func _record_hall(lib: Story.Library) -> int:
	return _opening(lib, "lira", "records.arrive",
		["LIRA|The Foundry writes everything down. Orders, repairs, what it builds and why.",
		"LIRA|If there's an answer to the dark, someone here wrote it on a page. I mean to read it."],
		"records.orion", ["ORION|You are reading the Foundry's records. Few people come here to read.",
		"LIRA|Then they're missing the best part of the building. And you? You don't move like the others.",
		"ORION|I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.",
		"LIRA|A machine that chose. That isn't in any book I've read.|Walk beside me. I have questions./Walk ahead, where I can study you."],
		["ORION|Beside. Then you should know I cannot lie, not even to be kind.", "LIRA|Good. Then I'll ask the hard ones first."],
		["ORION|Ahead. Study me as long as you like. I am not sure what you will find."])

func _front_gate(lib: Story.Library) -> int:
	return _opening(lib, "xaj", "gate.arrive",
		["XAJ|The Foundry's front gate. I've never gone in the back way of anything, and I won't start here.",
		"XAJ|And it shuts behind me. No refunds, then.",
		"XAJ|Everyone's afraid of what's coming, and nobody can tell me what it's worth. I mean to find out first."],
		"gate.orion", ["ORION|You came in through the front gate. I have not seen anyone do that.",
		"XAJ|Few have my manners. And you haven't swung at me yet. Either you're a bargain or a trap.",
		"ORION|I stopped obeying the Foundry. The way out runs past the Protocol, and I cannot open the last door alone.",
		"XAJ|A machine asking for help. What are you offering?",
		"ORION|Nothing you could sell. I know the way, and I will walk it with you.",
		"XAJ|Then you're the first honest seller I've met all year.|Walk beside me. That's a fair price./Walk ahead. Free things cost the most."],
		["ORION|Beside, then. I still own nothing.", "XAJ|You keep saying that like it's a bad deal."],
		["ORION|Ahead. Count what I cost you. I would like to know the sum."])

## An opening's two scenes: `arrive`, then `head` up to the choice (`line|first/second`), then what each pick shows and sets.
func _opening(lib: Story.Library, lead: String, arrive: String, arrival: Array, meet: String, head: Array, trusted: Array, watched: Array) -> int:
	var bad := 0
	var got_arrival := _lines(lib, arrive, {"lead": lead})
	if got_arrival != arrival:
		print("MISMATCH %s: %s" % [arrive, got_arrival])
		bad += 1
	var after := {0: ["trusted", trusted], 1: ["watched", watched]}
	for pick: int in after:
		var r := Story.Runner.start(meet, lib, Story.State.from_json({"flags": {"lead": lead}}))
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
			print("MISMATCH %s pick %d: %s" % [meet, pick, got])
			bad += 1
	return bad
