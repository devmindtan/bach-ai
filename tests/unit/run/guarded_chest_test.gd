extends RefCounted
## P3 (production/plans/2026-12-03-player-feedback.md): the guarded chest appears at its time with its guards round
## it, and drops as a chest only when every guard is dead.

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_guards_then_chest() -> void:
	var r: Node = Run.new()
	var m := {"blob": {"sprite": "blob", "behaviour": "chase", "hp": 5.0, "damage": 1.0, "speed": 0.0, "xp": 1.0}}
	var sheet := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	r.enemies = Enemies.new(m, {"max_enemies": 20, "separation": {"push": 0.0}}, {"blob": sheet}, 1)
	r.stage = {"waves": [{"monster": "blob"}]}
	r.pickups = Pickups.new({}, 20)
	var g := GuardedChest.new(r, {"at": 10.0, "count": 4, "dist": 200.0, "ring": 40.0})
	r.clock = 5.0
	g.step()
	_check(r.enemies.count == 0, "nothing before its time")
	r.clock = 10.0
	g.step()
	_check(g.guards.size() == 4 and r.enemies.count == 4, "4 guards out, got %d" % g.guards.size())
	r.enemies.hit_circle(g.pos, 80.0, 100.0, 0.0, "test")
	r.enemies.step(0.01, Vector2(9999, 0), Vector2(9999, 0))
	for k in 60:   # the dying animations end
		r.enemies.step(0.05, Vector2(9999, 0), Vector2(9999, 0))
	g.step()
	_check(g.done, "the chest is free once the guards are dead")
	r.free()
