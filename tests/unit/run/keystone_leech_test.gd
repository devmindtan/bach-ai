extends RefCounted
## Plan E2 (review 2026-12-05): Hút máu was the keystone of 30/56 card trees, mages' and archers' too. Leech stays
## with the Kiếm sĩ and Sát thủ (melee / blood); mage and archer trees get "kill_cd": each kill by the skill takes
## seconds off its own cooldown.

var failures: Array[String] = []


func _class_of() -> Dictionary:
	var out := {}
	for c in ["knight", "mage", "archer", "assassin"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/upgrades_%s.json" % c))
		for u: Dictionary in (d["upgrades"] if d is Dictionary else d):
			out[String(u["id"])] = c
	return out


func test_no_leech_keystone_in_mage_or_archer_trees() -> void:
	var cls := _class_of()
	var cards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/card_trees.json"))["cards"]
	for sid: String in cards:
		if String(cls.get(sid, "")) not in ["mage", "archer"]:
			continue
		for n: Dictionary in cards[sid]["nodes"]:
			if n.get("mods", {}).has("leech"):
				failures.append("%s keeps the Hút máu keystone" % sid)


func test_kill_cd_cut() -> void:
	if not is_equal_approx(CardTree.kill_cd_left(2.0, 3, 0.4), 0.8):
		failures.append("3 kills x 0.4 s off 2.0 s should leave 0.8 s")
	if CardTree.kill_cd_left(0.5, 5, 0.4) != 0.0:
		failures.append("the cut stops at 0")
