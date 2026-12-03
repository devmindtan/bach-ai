extends RefCounted
## Bug 2026-12-03: the --crowd ring (skill clips, shots, the DPS bench) was spawned before the run scaled monster hp,
## so --monster-hp and the stage hp never reached it and the ring died at the first hit. The spawn must come after
## the scaling in run.gd's setup.

var failures: Array[String] = []


func test_crowd_ring_is_spawned_after_the_hp_scaling() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/run.gd")
	var scale_at := src.find("enemies.k_hp[k] *= monster_hp_mul")
	var crowd_at := src.find("for k in _crowd:")
	if scale_at < 0 or crowd_at < 0:
		failures.append("run.gd no longer has the hp scaling or the crowd loop (update this test)")
		return
	if crowd_at < scale_at:
		failures.append("the --crowd ring is spawned before monster hp is scaled: it ignores --monster-hp")
