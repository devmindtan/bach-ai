extends RefCounted
## Android gaps (design-web mobile-gaps stage / detail / trials): the phone stage page shows the difficulty with a
## Vietnamese comma, the deck the run takes, and a phone Chi tiết page.

var failures: Array[String] = []


func test_multiplier_text() -> void:
	var scr: GDScript = load("res://src/front/stage_select.gd")
	if scr._dec(2.666) != "2,67":
		failures.append("2.666 → %s, want 2,67" % scr._dec(2.666))


func test_phone_parts_exist() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/stage_select.gd")
	for f: String in ["_m_deck_row(iw)", "_m_stage_page(root)", "\"Độ khó\""]:
		if not src.contains(f):
			failures.append("phone stage page lacks %s" % f)
