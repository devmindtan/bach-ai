extends RefCounted
## Phone audit 2026-12-08 (04d-level-up-hidden-phone): the "Đang xem chiến trường" strip kept the PC's 18 px links
## (~30 px tall, under the 64 px touch size) and touched the timer. The phone peek puts "Hiện thẻ" and "Nhân vật"
## as 72 px rail buttons where "Ẩn bảng" was.

var failures: Array[String] = []


func test_phone_peek_buttons() -> void:
	if LevelUpMobile.PEEK_ACTIONS.size() != 2 or String(LevelUpMobile.PEEK_ACTIONS[0][0]) != "Hiện thẻ":
		failures.append("phone peek actions: %s" % [LevelUpMobile.PEEK_ACTIONS])
	if LevelUpMobile.PEEK_H < 64.0:
		failures.append("phone peek buttons %s px tall, want >= 64" % LevelUpMobile.PEEK_H)


func test_run_panels_routes_peek_on_phone() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	if not src.contains("LevelUpMobile.show_peek(self)"):
		failures.append("run_panels.show_peek does not route to the phone peek")
