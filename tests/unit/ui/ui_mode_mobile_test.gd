extends RefCounted
## User 2026-12-05: the phone build is the PC game shrunk; it needs its own scale and a closer camera ("gameplay cũng cần
## gần hơn"), PC kept as is. UiMode.mobile_for decides it (a phone, or --mobile-ui for shots on a desktop); run_config
## "mobile" holds the camera zoom and HUD scale (design-web specs/mobile.md: hero ~8 mm, text >= 2.2 mm on a 6" phone).

var failures: Array[String] = []


func test_mobile_mode_only_on_phones_or_the_flag() -> void:
	if UiMode.mobile_for(false, []):
		failures.append("a desktop without --mobile-ui must stay PC")
	if not UiMode.mobile_for(true, []):
		failures.append("a phone must be mobile")
	if not UiMode.mobile_for(false, ["--mobile-ui"]):
		failures.append("--mobile-ui must turn mobile on for shots")


func test_run_config_mobile_scales_are_closer_than_pc() -> void:
	var m: Dictionary = GameData.load_json("res://assets/data/run_config.json").get("mobile", {})
	var zoom := float(m.get("camera_zoom", 1.0))
	var hud := float(m.get("hud_scale", 1.0))
	if zoom < 1.3 or zoom > 2.0:
		failures.append("mobile camera_zoom %s not in 1.3..2.0" % zoom)
	if hud < 1.3 or hud > 2.0:
		failures.append("mobile hud_scale %s not in 1.3..2.0" % hud)


## User 2026-12-05: "không hướng dẫn phím abc gì hết vì có phím đâu": on a phone every key hint goes, a line that is
## only key hints becomes empty, a button keeps its words.
func test_key_hints_are_stripped_on_phones() -> void:
	var cases := [
		["Xem đủ chỉ số ▸ (C)", "Xem đủ chỉ số ▸"],
		["Thôi (Esc)", "Thôi"],
		["Quay lại chọn thẻ (Tab)", "Quay lại chọn thẻ"],
		["Nhận (Enter)", "Nhận"],
		["[  ]  Không hỏi lại (Space)", "[  ]  Không hỏi lại"],
		["↑ ↓ chọn · Enter nhận · Esc về sổ", ""],
		["D / Esc đóng", ""],
		["tự cuộn · ↑ ↓ cuộn nhanh · Esc về tiêu đề", ""],
		["Tiêu đề: về màn hình tiêu đề; đổi nhân vật ở đó (Esc).", "Tiêu đề: về màn hình tiêu đề; đổi nhân vật ở đó."],
		["Ải 1–10 · trùm ở Ải 10", "Ải 1–10 · trùm ở Ải 10"],
		["Vàng (VIP)", "Vàng (VIP)"],
		["Đang có 5 → 3", "Đang có 5 → 3"],
	]
	for c: Array in cases:
		var got := UiMode.strip_keys(String(c[0]), true)
		if got != String(c[1]):
			failures.append("strip_keys(%s) = '%s', want '%s'" % [c[0], got, c[1]])
	if UiMode.strip_keys("Thôi (Esc)", false) != "Thôi (Esc)":
		failures.append("PC keeps its key hints")
