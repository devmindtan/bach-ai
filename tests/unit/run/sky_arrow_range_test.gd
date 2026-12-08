extends RefCounted
## User 2026-12-08: "Phát tên xuyên trời hơi dài hãy giới hạn phạm vi lại": the shot reaches about half the
## 1280-wide view (was 520 px, past the screen edge from the hero).

var failures: Array[String] = []


func test_sky_arrow_reach_is_limited() -> void:
	var s: Dictionary = GameData.load_json("res://assets/data/upgrades_archer.json")["skills"]["charged_shot"]
	var reach := float(s.get("beam_len", 9999.0))
	if reach > 360.0:
		failures.append("Phát tên xuyên trời reaches %d px (want <= 360)" % reach)
