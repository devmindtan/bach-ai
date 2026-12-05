extends RefCounted
## User 2026-12-05: monster shots need no red warning ring (every shooter, not only the mushroom). The dark disc
## under a bolt stays (it keeps a bolt readable over skill effects, plan 2026-12-03 A3).

var failures: Array[String] = []


func test_monster_bolts_have_no_red_rim() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/fx/boss_view.gd")
	if "run.draw_arc(en.bolt_pos[b]" in src:
		failures.append("monster bolts still draw the pulsing red rim")
	if not "run.draw_circle(en.bolt_pos[b]" in src:
		failures.append("the dark disc under a bolt is gone too")
