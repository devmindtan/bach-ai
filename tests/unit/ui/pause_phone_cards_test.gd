extends RefCounted
## U2 (polish loop 2026-12-08): the phone pause list cut each card at "…" and dropped the skill numbers the PC
## pause shows (Sát thương 57 · Hồi chiêu 0,54 s · Vùng x1,30). Each row now carries the numbers and the whole desc.

var failures: Array[String] = []


func test_skill_row_carries_its_numbers() -> void:
	var o := {"skill": true, "level": 5, "max": 5, "desc": "Tự chém một nhát kiếm ngắn về phía quái gần nhất. Mỗi cấp: +10%."}
	var si := {"damage": 57.0, "cooldown": 0.54, "size": 1.3, "count": 1}
	var sub := LevelUpMobile.owned_sub(o, si)
	for want in ["Chiêu", "Cấp 5/5", "57", "0,54 s", "x1,30"]:
		if not sub.contains(want):
			failures.append("skill row '%s' lacks '%s'" % [sub, want])


func test_stat_row_has_no_numbers_line() -> void:
	var sub := LevelUpMobile.owned_sub({"skill": false, "level": 2, "max": 99, "desc": "+15% sát thương."}, {})
	if sub != "Chỉ số · Cấp 2":
		failures.append("stat row sub '%s'" % sub)


func test_desc_wraps_instead_of_ellipsis() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/level_up_mobile.gd")
	var body := src.get_slice("static func _owned_strip(", 1).get_slice("\nstatic func ", 0)
	if body.contains("OVERRUN_TRIM_ELLIPSIS"):
		failures.append("_owned_strip still trims the card text with …")
	if not body.contains("AUTOWRAP_WORD_SMART"):
		failures.append("_owned_strip does not wrap the desc")
