extends RefCounted
## 2026-12-04: card and UI icons sit in the middle of their frame. Some were drawn leaning 2-3 px to one side
## (haste, steady_hand, the on-hit buff item), so they looked shifted in the card slot next to the others.

var failures: Array[String] = []
const MAX_OFF := 1.0   # px between the opaque box's centre and the frame's centre


func _check_set(set_name: String) -> void:
	var dir := "res://assets/sprites/custom/%s/" % set_name
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + set_name + ".json"))
	var img := Image.load_from_file(dir + set_name + "_strip.png")
	var fw := int(meta["frame_size"][0])
	var fh := int(meta["frame_size"][1])
	for a: Dictionary in meta["animations"]:
		var used := img.get_region(Rect2i(int(a["start"]) * fw, 0, fw, fh)).get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var off := Vector2(used.position) + Vector2(used.size) / 2.0 - Vector2(fw, fh) / 2.0
		if absf(off.x) > MAX_OFF or absf(off.y) > MAX_OFF:
			failures.append("%s/%s is off by %s" % [set_name, a["name"], off])


func test_card_icons_are_centred() -> void:
	_check_set("card-icons")


func test_ui_icons_are_centred() -> void:
	_check_set("ui-icons")
