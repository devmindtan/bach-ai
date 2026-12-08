extends RefCounted
## Phone audit 2026-12-08: "Quay x1 · 10 đá" with too few đá was a dead, half-faded button on a phone; a touch now says
## "Cần 10 đá, đang có 0" (the same words as the equipment's "Thiếu vàng").

var failures: Array[String] = []


func test_short_text() -> void:
	var scr: GDScript = load("res://src/front/gacha.gd")
	if scr.short_text(10, 0) != "Cần 10 đá, đang có 0":
		failures.append("short text: %s" % scr.short_text(10, 0))
	var src := FileAccess.get_file_as_string("res://src/front/gacha.gd")
	if not src.contains("Notice.note(\"Thiếu đá\", short_text("):
		failures.append("phone spin with too few đá gives no feedback")
