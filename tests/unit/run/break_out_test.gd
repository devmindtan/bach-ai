extends RefCounted
## P2 (production/plans/2026-12-03-player-feedback.md): Thoát vây throws a ring of monsters out when the hero is hit
## while touched from 3 or more sides; a monster on one side only does not trigger it.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _enemies() -> Enemies:
	var m := {"blob": {"sprite": "blob", "behaviour": "chase", "hp": 100.0, "damage": 1.0, "speed": 0.0, "xp": 1.0}}
	var sheet := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	return Enemies.new(m, {"max_enemies": 10, "separation": {"push": 0.0}}, {"blob": sheet}, 1)


func test_three_sides_count_as_surrounded() -> void:
	var e := _enemies()
	for p: Vector2 in [Vector2(30, 0), Vector2(-30, 0), Vector2(0, 30)]:
		e.spawn("blob", p)
	_check(e.sides_blocked(Vector2.ZERO, 48.0) == 3, "3 sides blocked, got %d" % e.sides_blocked(Vector2.ZERO, 48.0))


func test_one_side_is_not_surrounded() -> void:
	var e := _enemies()
	e.spawn("blob", Vector2(30, 0))
	e.spawn("blob", Vector2(34, 8))
	_check(e.sides_blocked(Vector2.ZERO, 48.0) == 1, "two monsters on one side block 1 side")


func test_knock_ring_throws_monsters_outward() -> void:
	var e := _enemies()
	e.spawn("blob", Vector2(30, 0))
	e.spawn("blob", Vector2(300, 0))
	_check(e.knock_ring(Vector2.ZERO, 110.0, 500.0) == 1, "only the near monster moves")
	_check(e.knock[0].x > 0.0, "it is thrown away from the hero")
