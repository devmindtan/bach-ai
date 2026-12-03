extends RefCounted
## User 2026-12-03 ("quái chia đôi + né đạn"): Đỉa Mẹ splits into two Đỉa Con when it dies; Chuồn Chuồn Đầm sidesteps a
## shot flying at it and keeps still about a shot that misses its line.

var failures: Array[String] = []


func _field() -> Enemies:
	var monsters := GameData.load_json("res://assets/data/monsters.json")
	var sheet := SpriteSheet.from_meta("x", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	var sheets := {}
	for id: String in monsters:
		if not id.begins_with("_"):
			sheets[String(monsters[id].get("sprite", id))] = sheet
	var e := Enemies.new({"mire_slime": monsters["mire_slime"], "mire_slimelet": monsters["mire_slimelet"],
		"marsh_bat": monsters["marsh_bat"]}, {"max_enemies": 16, "separation": {"push": 0.0}}, sheets, 1)
	return e


func test_mire_slime_splits_into_two_small_ones() -> void:
	var e := _field()
	e.spawn("mire_slime", Vector2(200, 0))
	e._damage(0, 10000.0, Vector2.ZERO, "blade_arc")
	e.step(0.016, Vector2.ZERO, Vector2.ZERO)
	var small := 0
	for i in e.count:
		if e.state[i] != Enemies.DYING and e.kind_ids[e.kind[i]] == "mire_slimelet":
			small += 1
	if small != 2:
		failures.append("Đỉa Mẹ should leave 2 Đỉa Con, left %d" % small)


func test_marsh_bat_sidesteps_a_shot_flying_at_it() -> void:
	var e := _field()
	e.spawn("marsh_bat", Vector2(200, 0))
	e.step(0.0001, Vector2(-400, 0), Vector2(-400, 0))
	var c := e.center_of(0)
	e.threats = [[c - Vector2(60, 0), Vector2(500, 0)]]   # a shot 60 px away flying straight at it
	for i in 10:
		e.step(1.0 / 60.0, Vector2(-400, 0), Vector2(-400, 0))
	var moved := e.center_of(0) - c
	if absf(moved.y) < 15.0:
		failures.append("the bat should sidestep across the shot's line, moved %s" % moved)
