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


## Phone trials list (design-web mobile-gaps trials): each strip names the rule and "Ải 8 · 3 phút · Tẩy Tủy Đan +2 / +1".
func test_trial_meta_line() -> void:
	var scr: GDScript = load("res://src/front/stage_select.gd")
	var t: String = scr.trial_meta({"base": 8, "duration": 180}, 2, 1)
	if t != "Ải 8 · 3 phút · Tẩy Tủy Đan +2 / +1":
		failures.append("trial meta: %s" % t)
	var src := FileAccess.get_file_as_string("res://src/front/stage_select.gd")
	if not src.contains("trial_meta(c, int(_challenges.data"):
		failures.append("phone trials list does not show the meta line")


## Phone audit 2026-12-08: a locked mode chip (Vô tận / Thử thách) was disabled with no word why; touching it now
## says "Mở khi vượt Ải N" like the PC.
func test_locked_mode_says_why() -> void:
	var scr: GDScript = load("res://src/front/stage_select.gd")
	if scr.mode_lock_text(12) != "Mở khi vượt Ải 12":
		failures.append("mode lock text: %s" % scr.mode_lock_text(12))
	var src := FileAccess.get_file_as_string("res://src/front/stage_select.gd")
	if not src.contains("Notice.note(String(md[1]), mode_lock_text("):
		failures.append("a locked phone mode chip gives no feedback")
