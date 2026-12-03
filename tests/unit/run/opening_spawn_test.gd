extends RefCounted
## P1 (production/plans/2026-12-03-player-feedback.md): early monsters appear just outside the view, not on the far
## ring, so the first level comes in about 10 s.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_edge_points_sit_just_outside_the_view() -> void:
	var e := Enemies.new({}, {"max_enemies": 4}, {}, 7)
	e.arena_half = 5000.0
	for k in 200:
		var p := e.edge_point(Vector2(100, 50), Vector2(640, 360), 40.0)
		var d := (p - Vector2(100, 50)).abs()
		var outside := d.x >= 680.0 - 0.01 or d.y >= 400.0 - 0.01
		var near := d.x <= 680.01 and d.y <= 400.01
		_check(outside and near, "point %s is not on the view edge + 40 px" % p)
		if not (outside and near):
			return
