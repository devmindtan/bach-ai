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


func test_no_two_skills_share_a_vector_icon() -> void:
	# 2026-11-29: Tên xuyên was first given Tên nhanh's arrow-flights
	var map: Dictionary = GameData.load_json("res://assets/data/card_icons.json").get("skills", {})
	var owner := {}
	for id: String in map:
		var svg := String(map[id])
		if owner.has(svg):
			failures.append("%s and %s share the icon %s" % [owner[svg], id, svg])
		owner[svg] = id


func test_skill_icons_leave_a_margin_round_the_art() -> void:
	# user 2026-11-30: edge-to-edge vector icons ran over the deck's slot frames and tick marks
	var img := (UiIcons.texture("blade_arc") as Texture2D).get_image()
	var edge := 8   # px of the 96 raster that must stay empty on every side
	for y in img.get_height():
		for x in img.get_width():
			if (x < edge or y < edge or x >= img.get_width() - edge or y >= img.get_height() - edge) and img.get_pixel(x, y).a > 0.05:
				failures.append("blade_arc icon has art at the edge (%d, %d)" % [x, y])
				return


func test_every_plain_stat_card_has_a_vector_icon() -> void:
	# user 2026-11-30: two archer stat cards still showed pixel icons, drawn as black blobs in the deck
	var vec: Dictionary = GameData.load_json("res://assets/data/card_icons.json").get("vector", {})
	for cls in ["knight", "mage", "archer", "assassin"]:
		for u: Dictionary in GameData.load_json("res://assets/data/upgrades_%s.json" % cls).get("upgrades", []):
			var id := String(u.get("id", ""))
			if String(u.get("kind", "")) == "stat" and not id.begins_with("sp_") and not vec.has(String(u.get("icon", id))):
				failures.append("%s stat card %s has no vector icon" % [cls, id])
