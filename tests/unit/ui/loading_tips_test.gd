extends RefCounted
## Android evidence 30-loading-3 (2026-12-08): the phone loading screen said "Bấm C ở sổ để xem đủ chỉ số." — a key
## tip on a phone with no keyboard. Phone tips name touch controls; the tip text is phone size.

var failures: Array[String] = []


func test_phone_tips_name_no_keys() -> void:
	var scr: GDScript = load("res://src/front/loading.gd")
	var tips: Array = scr.tips(true)
	if tips.size() != scr.tips(false).size():
		failures.append("phone and PC tip lists differ in length")
	for t: String in tips:
		for k: String in ["Space", "Bấm C", "phím", "Tab"]:
			if t.contains(k):
				failures.append("phone tip names a key: %s" % t)


func test_phone_tip_size() -> void:
	var scr: GDScript = load("res://src/front/loading.gd")
	if scr.tip_size(true) < 28 or scr.tip_size(false) != 20:
		failures.append("tip sizes phone %d / PC %d" % [scr.tip_size(true), scr.tip_size(false)])
