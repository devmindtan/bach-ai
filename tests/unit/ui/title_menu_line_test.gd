extends RefCounted
## User 2026-12-08 (Android): "cái đường highline đang đè lên chữ phía dưới": the ember underline of a focused
## title word sits on the button's bottom edge; the small line under "Tiếp tục" must start below it.

const Title := preload("res://src/front/title.gd")

var failures: Array[String] = []


func test_sub_line_starts_below_the_underline() -> void:
	for phone: bool in [true, false]:
		var under := Title.item_height(phone) + Title.UNDERLINE
		if Title.sub_line_y(phone) < under + 4.0:
			failures.append("%s: sub line at %.0f, underline ends at %.0f" % ["phone" if phone else "pc", Title.sub_line_y(phone), under])
