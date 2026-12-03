extends RefCounted
## User 2026-12-03 (numbers piled up in a crowd): a hit landing on a number shown less than 0.25 s ago adds to it.

var failures: Array[String] = []


func _numbers() -> Node:
	var r: Node = (load("res://src/run/run.gd") as GDScript).new()
	for a: Variant in [r._num_pos, r._num_val, r._num_crit, r._num_t]:
		a.resize(4)
	r._num_t.fill(-1.0)
	r._num_pos[0] = Vector2(100, 100)
	r._num_val[0] = 10.0
	r._num_crit[0] = 0
	r._num_t[0] = 0.1
	return r


func test_a_hit_on_a_fresh_number_adds_to_it() -> void:
	var r := _numbers()
	if not r.merge_number(Vector2(104, 98), 7.0, 0):
		failures.append("a hit 4 px away from a 0.1 s old number should merge")
	if not is_equal_approx(r._num_val[0], 17.0):
		failures.append("the number should read 17, reads %s" % r._num_val[0])
	r.free()


func test_far_old_or_crit_hits_open_their_own_number() -> void:
	var r := _numbers()
	if r.merge_number(Vector2(140, 100), 7.0, 0):
		failures.append("a hit 40 px away merged")
	if r.merge_number(Vector2(100, 100), 7.0, 1):
		failures.append("a crit merged into a plain number")
	r._num_t[0] = 0.4
	if r.merge_number(Vector2(100, 100), 7.0, 0):
		failures.append("a hit merged into a 0.4 s old number")
	r.free()
