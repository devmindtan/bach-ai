extends RefCounted
## Plan V7 (2026-12-04): every equipment icon fills its 24 px frame like the rest of the set. Mage robes, assassin hoods
## and daggers were cut 1:1 from the drawing at 13-14 px and read as tiny next to 21 px boots and swords.

var failures: Array[String] = []
const MIN_EXTENT := 16   # the long side of an icon's opaque pixels


func test_every_gear_icon_fills_its_frame() -> void:
	var dir := "res://assets/sprites/custom/gear-icons/"
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "gear-icons.json"))
	var img := Image.load_from_file(dir + "gear-icons_strip.png")
	var fw := int(meta["frame_size"][0])
	for a: Dictionary in meta["animations"]:
		var used := img.get_region(Rect2i(int(a["start"]) * fw, 0, fw, fw)).get_used_rect()
		if maxi(used.size.x, used.size.y) < MIN_EXTENT:
			failures.append("%s is %d px (< %d)" % [a["name"], maxi(used.size.x, used.size.y), MIN_EXTENT])
