extends RefCounted
## Plan 2026-12-05 A8: an empty slot on the phone equipment page shows a faint icon of what goes there.

const Equipment := preload("res://src/front/equipment.gd")

var failures: Array[String] = []


func test_every_slot_of_every_class_has_a_hint_icon() -> void:
	var defs: Dictionary = GameData.load_json("res://assets/data/items.json")["equipment"]
	for cls: String in ["knight", "mage", "archer", "assassin"]:
		for slot: String in Profile.slots_for(cls):
			var ic := Equipment.slot_hint_icon(defs, cls, slot)
			if ic == "":
				failures.append("%s %s: no hint icon" % [cls, slot])
			elif UiIcons.texture(ic) == null:
				failures.append("%s %s: hint icon %s has no texture" % [cls, slot, ic])


func test_hint_is_the_classs_common_item_of_that_slot() -> void:
	var defs := {"a": {"slot": "head", "class": "mage", "rarity": "rare", "icon": "a_ic"},
		"b": {"slot": "head", "class": "mage", "rarity": "common", "icon": "b_ic"},
		"c": {"slot": "head", "class": "knight", "rarity": "common", "icon": "c_ic"}}
	if Equipment.slot_hint_icon(defs, "mage", "head") != "b_ic":
		failures.append("mage head hint: %s" % Equipment.slot_hint_icon(defs, "mage", "head"))
