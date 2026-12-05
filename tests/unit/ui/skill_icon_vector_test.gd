extends RefCounted
## User 2026-12-05 (Bách khoa, Kỹ năng): a skill icon sits in the middle of its square and the 144 px one on the right
## page is sharp. The SVG drawings are not centred in their own viewBox (Lướt leans left), and they were rasterised at
## 96 px then stretched to 144.

var failures: Array[String] = []
const BIG := 144


func test_skill_icons_are_centred_and_raster_big_enough() -> void:
	var map: Dictionary = GameData.load_json("res://assets/data/card_icons.json")["skills"]
	for id: String in map:
		var t := UiIcons.card_texture(id)
		if t == null:
			continue
		var img := t.get_image()
		if img.get_width() < BIG:
			failures.append("%s rasterised at %d px (< %d)" % [id, img.get_width(), BIG])
		var u := img.get_used_rect()
		var off := Vector2(u.position) + Vector2(u.size) / 2.0 - Vector2(img.get_size()) / 2.0
		if absf(off.x) > img.get_width() / 48.0 or absf(off.y) > img.get_height() / 48.0:
			failures.append("%s off centre by %s of %d" % [id, off, img.get_width()])
