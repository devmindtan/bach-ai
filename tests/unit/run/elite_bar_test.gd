extends RefCounted
## The big HUD bar of an elite (user 2026-11-30: "đánh tinh anh cây máu không giảm mà vẫn chết"): an elite spawned
## late in a run has more hp than its kind's base (spawn_hp_mul); the bar measured it against the base, so it sat
## full until the elite was nearly dead.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_a_late_elite_bar_drops_from_the_first_hit() -> void:
	var elite := {"sprite": "tree", "behaviour": "chase", "hp": 100.0, "damage": 1.0, "speed": 1.0, "xp": 1.0}
	var sheet := SpriteSheet.from_meta("tree", {"frames": 1, "frame_size": [48, 48], "fps": 8.0, "anchor": [24.0, 47.0],
		"body": {"anim": "default", "center": [24.0, 30.0], "radius": 14.0}})
	var e := Enemies.new({"elite": elite}, {"max_enemies": 5, "separation": {"push": 0.0}}, {"tree": sheet}, 1)
	e.spawn_hp_mul = 3.0
	e.spawn("elite", Vector2.ZERO)
	e.hp[0] = 250.0   # 300 at spawn, 50 taken
	var b: Vector2 = RunHud.big_bar(e, 0)
	_check(is_equal_approx(b.y, 300.0), "bar max is the hp it spawned with, got %s" % b.y)
	_check(b.x < b.y, "bar shows the damage taken, got %s / %s" % [b.x, b.y])


## Root cause: when a monster died, _remove moved the last monster into its slot but not hp_cap (nor the corrode,
## holy, calm and shell arrays), so an elite / boss moved into the slot of a dead slime kept the slime's max hp:
## the bar read hp against the wrong cap (Vua Thạch Nhầy showed 27810 hp against a cap of 63).
func test_a_moved_monster_keeps_its_own_max_hp_and_statuses() -> void:
	var mob := {"sprite": "tree", "behaviour": "chase", "hp": 10.0, "damage": 1.0, "speed": 1.0, "xp": 1.0}
	var sheet := SpriteSheet.from_meta("tree", {"frames": 1, "frame_size": [48, 48], "fps": 8.0, "anchor": [24.0, 47.0],
		"body": {"anim": "default", "center": [24.0, 30.0], "radius": 14.0}})
	var e := Enemies.new({"mob": mob}, {"max_enemies": 5, "separation": {"push": 0.0}}, {"tree": sheet}, 1)
	e.spawn("mob", Vector2.ZERO)
	e.spawn_hp_mul = 30.0
	e.spawn("mob", Vector2(200, 0))
	e.corrode_t[1] = 4.0
	e.holy_t[1] = 2.0
	e._remove(0)
	_check(is_equal_approx(e.hp_cap[0], 300.0), "moved monster keeps its 300 max hp, got %s" % e.hp_cap[0])
	_check(is_equal_approx(e.corrode_t[0], 4.0) and is_equal_approx(e.holy_t[0], 2.0), "moved monster keeps its statuses")


## Guard: every per-monster array (resized to capacity) is moved in _remove, so a new array cannot be forgotten.
func test_every_per_monster_array_moves_on_remove() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/core/enemies.gd")
	var body := src.substr(src.find("func _remove("))
	body = body.substr(0, body.find("\nfunc ", 10))
	var re := RegEx.create_from_string("(?m)^\\s*([a-z_]+)\\.resize\\(capacity\\)")
	var missing := []
	for m in re.search_all(src):
		var n := m.get_string(1)
		if n != "a" and not body.contains("%s[i] = %s[last]" % [n, n]):
			missing.append(n)
	_check(missing.is_empty(), "_remove forgets %s" % [missing])
