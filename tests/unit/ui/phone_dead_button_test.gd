extends RefCounted
## Phone audit 2026-12-08: five phone buttons were disabled with no word why (lobby tabs, mode chips, gacha spin,
## skill tree Học / Tẩy tuỷ, card tree Nâng): a touch did nothing. On a phone a button that cannot run stays faded
## but takes the touch and says why (Notice.note). Every `.disabled =` left in phone code is listed here with the
## reason the screen already shows; a new one fails until it says why or is added with its reason.

var failures: Array[String] = []

const ALLOWED := {
	"card_tree.gd:rs": "the label reads \"hoàn 0 Mảnh\"",
	"characters.gd:make": "the class row says when it opens",
	"deck.gd:b": "Cây thẻ only greys for a card with no tree",
	"equipment.gd:enh": "the label reads the maxed enhance",
	"missions.gd:go": "the panel reads \"Đang chờ nhận: 0\"",
	"stage_select.gd:go": "the heading reads \"Chưa mở\"",
	"event_mobile.gd:take": "the hp cost is shown against the hp",
	"level_up_mobile.gd:b": "the rail button reads its charges (x0)",
}


func test_phone_code_has_no_unexplained_disabled_button() -> void:
	var re := RegEx.create_from_string("(?m)^\\s*(\\w+)\\.disabled = ")
	for dir: String in ["res://src/front", "res://src/lobby", "res://src/run/ui"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(dir + "/" + f)
			var i := src.find("func _build_mobile")
			if not f.ends_with("_mobile.gd"):
				if i < 0:
					continue
				src = src.substr(i)
			for m in re.search_all(src):
				var key := "%s:%s" % [f, m.get_string(1)]
				if not ALLOWED.has(key):
					failures.append("%s disables a phone button with no word why (see this test's header)" % key)


func test_shop_refusal_is_a_warning_note() -> void:
	# 11c-shop-short-phone: "Thiếu vàng" showed with the green done edge; a refusal has the red edge (warn)
	var src := FileAccess.get_file_as_string("res://src/run/ui/event_mobile.gd")
	if not src.contains("\"Cần %d vàng\" % price, null, true)"):
		failures.append("the shop's \"Thiếu vàng\" note is not a warning (red edge)")
