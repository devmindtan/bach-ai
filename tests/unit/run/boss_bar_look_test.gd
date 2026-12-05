extends RefCounted
## User 2026-12-05: "thanh máu boss sao chưa quay trở về như cũ?" — the old boss bar had no paper background (it got
## the paper slip in bb2cf9a7, 2026-11-26). It is a dark strip again: no slip, no paper fill, light name, and no dim backdrop behind it either (user 2026-12-05: "vẫn có background màu đen... bỏ luôn").

var failures: Array[String] = []


func test_boss_bar_has_no_paper() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_hud.gd")
	var at := src.find("func _draw_boss_bar(")
	var end := src.find("\nfunc ", at + 1)
	var body := src.substr(at, end - at)
	for bad in ["_slip(", "Journal.PAPER", "Journal.INK_RED", "0.62))"]:   # 0.62: the dim backdrop (user: "bỏ luôn")
		if bad in body:
			failures.append("_draw_boss_bar still uses %s (the paper look)" % bad)
