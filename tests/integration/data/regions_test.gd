extends RefCounted
## Each region looks and sounds its own (design/regions.md, user 2026-11-18).

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_regions_have_distinct_music_and_props() -> void:
	var stages := GameData.load_json("res://assets/data/stages.json")
	var audio := GameData.load_json("res://assets/data/audio.json")
	var musics := {}
	var props := {}
	for r: Dictionary in stages["regions"]:
		var m := String(r.get("music", ""))
		_check(m != "" and audio["music"].has(m), "%s: music '%s' must be in audio.json" % [r["id"], m])
		_check(FileAccess.file_exists("res://assets/audio/music/%s.wav" % m), "%s: music file %s.wav" % [r["id"], m])
		musics[m] = true
		var p: Array = r.get("ground", {}).get("props", [])
		_check(not p.is_empty(), "%s: ground.props must list its decorations" % r["id"])
		props[str(p)] = true
	_check(musics.size() == stages["regions"].size(), "every region has its own music")
	_check(props.size() == stages["regions"].size(), "every region has its own props")


func test_challenges_have_their_music() -> void:
	var c := GameData.load_json("res://assets/data/challenges.json")
	var audio := GameData.load_json("res://assets/data/audio.json")
	var m := String(c.get("music", ""))
	_check(m != "" and audio["music"].has(m), "challenges.json music '%s' must be in audio.json" % m)


func test_regions_have_their_own_ambience() -> void:   # design/regions.md "Không khí vùng" (2026-12-06)
	var stages := GameData.load_json("res://assets/data/stages.json")
	var airs := {}
	for r: Dictionary in stages["regions"]:
		var amb: Dictionary = r.get("ambient", {})
		var air: Dictionary = amb.get("air", {})
		_check(not air.is_empty(), "%s: ambient.air (the airborne sprite) is missing" % r["id"])
		_check(not amb.get("decor", []).is_empty(), "%s: ambient.decor (ground decor) is missing" % r["id"])
		airs[String(air.get("sprite", ""))] = true
		var sprites: Array = [String(air.get("sprite", ""))]
		for d: Dictionary in amb.get("decor", []):
			sprites.append(String(d.get("sprite", "")))
		for s: String in sprites:
			_check(FileAccess.file_exists("res://assets/sprites/custom/%s/%s.json" % [s, s]), "%s: sprite %s not in the game" % [r["id"], s])
	_check(airs.size() == stages["regions"].size(), "every region has its own airborne ambience")
