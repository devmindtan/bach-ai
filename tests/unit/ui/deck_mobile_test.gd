extends RefCounted
## Android gaps (design-web mobile-gaps deck): the phone deck shows the points bar and opens a card odds page.

var failures: Array[String] = []


func test_points_bar_size() -> void:
	var scr: GDScript = load("res://src/front/deck.gd")
	var bar: Control = scr.points_bar(6, 9, 400.0)
	if bar.custom_minimum_size != Vector2(400, 14):
		failures.append("points bar size %s" % bar.custom_minimum_size)
	bar.free()


func test_phone_parts_exist() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/deck.gd")
	for f: String in ["points_bar(used, budget", "\"Tỉ lệ\"", "func _m_odds(root"]:
		if not src.contains(f):
			failures.append("phone deck lacks %s" % f)
