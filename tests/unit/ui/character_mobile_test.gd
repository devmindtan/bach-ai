extends RefCounted
## Android gaps (design-web mobile-gaps character): the phone character page shows the stat sources under each
## stat and each skill's real numbers.

var failures: Array[String] = []


func test_skill_numbers() -> void:
	var scr: GDScript = load("res://src/run/ui/level_up_mobile.gd")
	var t: String = scr.skill_numbers({"damage": 58.2, "cooldown": 0.41, "size": 1.3, "count": 6})
	if t != "58 · 0,41 s · vùng x1,30 · x6 lần":
		failures.append("skill numbers: %s" % t)
	t = scr.skill_numbers({"damage": 27.0, "cooldown": 0.9, "size": 0.9})
	if t.contains("lần"):
		failures.append("single cast shows a count: %s" % t)


func test_phone_parts_exist() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/level_up_mobile.gd")
	for f: String in ["stat_parts_line(run, key", "_skill_strip(run, si", "\"Chiêu thức\""]:
		if not src.contains(f):
			failures.append("phone character page lacks %s" % f)
