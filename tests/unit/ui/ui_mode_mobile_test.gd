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
