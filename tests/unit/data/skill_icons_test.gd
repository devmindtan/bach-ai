extends RefCounted
## Every skill card has a vector icon (user 2026-11-29: skill icons as vector, not pixel).

var failures: Array[String] = []


func test_every_skill_has_a_vector_icon() -> void:
	var map: Dictionary = GameData.load_json("res://assets/data/card_icons.json").get("skills", {})
	for cls in ["knight", "mage", "archer", "assassin"]:
		var d = GameData.load_json("res://assets/data/upgrades_%s.json" % cls)
		var items: Array = d if d is Array else d.get("upgrades", d.get("cards", []))
		for u in items:
			if u is Dictionary and String(u.get("kind", u.get("type", ""))) == "skill":
				var id := String(u.get("icon", u["id"]))
				var svg := String(map.get(id, ""))
				if svg == "" or not ResourceLoader.exists("res://assets/icons/skill/%s.svg" % svg):
					failures.append("%s (%s) has no vector icon" % [id, cls])
