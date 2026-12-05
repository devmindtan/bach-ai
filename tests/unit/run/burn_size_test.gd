extends RefCounted
## User 2026-12-05: "Hiệu ứng cháy trên những con boss nhỏ lại 1 xíu": the flame patch on a boss is smaller
## than on a normal monster of the same radius.

var failures: Array[String] = []


func test_boss_flame_is_a_bit_smaller() -> void:
	var normal: float = StatusView.flame_size(40.0, false)
	var boss: float = StatusView.flame_size(40.0, true)
	if not (boss < normal and boss >= normal * 0.6):
		failures.append("boss flame %.1f vs normal %.1f (want a bit smaller)" % [boss, normal])
