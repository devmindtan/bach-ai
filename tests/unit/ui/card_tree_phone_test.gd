extends RefCounted
## Phone audit 2026-12-08: the phone card tree disabled "Nâng ▸" when the node could not be bought, and _learn had no
## word for a failed buy, so a touch did nothing. On a phone it stays faded, takes the touch, and _learn says why.

var failures: Array[String] = []


func test_phone_up_is_not_dead_and_learn_says_why() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/card_tree.gd")
	var phone := src.substr(src.find("func _build_mobile"))
	if phone.contains("up.disabled = "):
		failures.append("phone card tree still disables Nâng")
	var learn := src.substr(src.find("func _learn"), 600)
	if not learn.contains("Notice.note(\"Chưa nâng được\""):
		failures.append("_learn gives no word when the buy fails")
