extends RefCounted
## F1 (production/plans/2026-12-03-player-feedback.md): a hit on the hero lights a red screen edge, stronger for a
## bigger share of max hp, and shows the hp lost in red over the hero.

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _run() -> Node:
	var r: Node = Run.new()
	r.cfg = {"hurt_feedback": {"edge_min": 0.35, "edge_per_share": 4.0, "edge_time": 0.6, "number": true}}
	r.stats = {"max_hp": 100.0}
	r._num_pos.resize(4)
	r._num_val.resize(4)
	r._num_crit.resize(4)
	r._num_tag.resize(4)
	r._num_t.resize(4)
	r._num_t.fill(-1.0)
	return r


func test_bigger_hit_lights_a_stronger_edge() -> void:
	var r := _run()
	r.hurt_feedback(5.0)
	var small: float = r.hurt_edge
	r.hurt_edge = 0.0
	r.hurt_feedback(15.0)
	_check(small > 0.0, "a small hit still shows the edge")
	_check(r.hurt_edge > small, "15%% of hp shows stronger than 5%% (%.2f vs %.2f)" % [r.hurt_edge, small])
	r.free()


func test_hit_shows_the_hp_lost_as_a_red_number() -> void:
	var r := _run()
	r.hurt_feedback(12.0)
	_check(r._num_t[0] == 0.0 and r._num_tag[0] == 3, "one red hero number")
	_check(is_equal_approx(r._num_val[0], 12.0), "it shows the 12 hp lost")
	r.free()


func test_no_feedback_when_nothing_was_lost() -> void:
	var r := _run()
	r.hurt_feedback(0.0)
	_check(r.hurt_edge == 0.0 and r._num_t[0] < 0.0, "a blocked hit (0 taken) shows nothing")
	r.free()
