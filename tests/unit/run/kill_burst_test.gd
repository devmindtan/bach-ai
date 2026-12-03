extends RefCounted
## F3 (production/plans/2026-12-03-player-feedback.md): a kill records the element of the finishing blow, and the
## run bursts it into shards of that element's colour.

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _enemies() -> Enemies:
	var m := {"blob": {"sprite": "blob", "behaviour": "chase", "hp": 5.0, "damage": 1.0, "speed": 0.0, "xp": 1.0}}
	var sheet := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	var e := Enemies.new(m, {"max_enemies": 10, "separation": {"push": 0.0}}, {"blob": sheet}, 1)
	e.set_species({}, {"fire_arrow": "fire"})
	return e


func test_kill_records_the_finishing_element() -> void:
	var e := _enemies()
	e.spawn("blob", Vector2.ZERO)
	e.hit_circle(Vector2.ZERO, 30.0, 50.0, 0.0, "fire_arrow")
	_check(e.kill_elem.size() == 1 and e.kill_elem[0] == "fire", "the kill is a fire kill, got %s" % [e.kill_elem])
	e.drain_kills()
	_check(e.kill_elem.is_empty(), "drained with the other kill lists")


func test_burst_takes_the_element_colour() -> void:
	var r: Node = Run.new()
	r.cfg = {"kill_burst": {"count": 6, "speed": 100.0, "life": 0.3, "max": 10, "colors": {"physical": "ffffff", "fire": "ff8a2a"}}}
	r.kill_burst(Vector2.ZERO, "fire")
	_check(r._shard_p.size() == 6 or Prefs.current().vfx != 0, "6 shards at full effects, got %d" % r._shard_p.size())
	_check(r._shard_c.is_empty() or r._shard_c[0].is_equal_approx(Color("ff8a2a")), "fire shards are orange")
	r.kill_burst(Vector2.ZERO, "fire")
	_check(r._shard_p.size() <= 10, "never more than max shards, got %d" % r._shard_p.size())
	r._step_shards(0.5)
	_check(r._shard_p.is_empty(), "shards fade after their life")
	r.free()
