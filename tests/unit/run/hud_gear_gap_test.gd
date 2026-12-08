extends RefCounted
## User 2026-12-08 (Android): the settings gear "hơi nằm lệch so với 2 tài nguyên": it sat 12 px past the last number
## while a number sits 6 px before the next icon. The gear keeps the same step as the kills / gold pairs.

var failures: Array[String] = []


func test_gear_keeps_the_pair_step() -> void:
	var w := 1560.0
	var gap := RunHud.gear_x(w) - RunHud.pairs_right(w)
	if not is_equal_approx(gap, RunHud.PAIR_GAP):
		failures.append("gear %.0f px after the last number, pairs step %.0f px" % [gap, RunHud.PAIR_GAP])
