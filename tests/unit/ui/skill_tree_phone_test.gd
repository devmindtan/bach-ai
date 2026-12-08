extends RefCounted
## Phone audit 2026-12-08: the phone skill tree disabled "Học" / "Tẩy tuỷ" when they could not run, so their own
## notes ("Thiếu Tinh hoa…", "Chưa tẩy tuỷ được…") never showed. On a phone they stay faded but take the touch.

var failures: Array[String] = []


func test_phone_buttons_are_not_dead() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/skill_tree.gd")
	var i := src.find("func _build_mobile")
	if i < 0:
		i = src.find("Tẩy tuỷ · 1 Tẩy Tủy Đan + %d vàng")
	var phone := src.substr(i)
	for bad: String in ["rs.disabled = ", "buy.disabled = "]:
		if phone.contains(bad):
			failures.append("phone skill tree still disables a button: %s" % bad)
