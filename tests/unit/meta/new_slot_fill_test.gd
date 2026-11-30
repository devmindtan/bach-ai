extends RefCounted
## A class that gains a slot (the mage's Sách, upgrade plan A4, 2026-11-30): an old save gets that slot's starter.

var failures: Array[String] = []


func test_old_mage_save_gets_the_starter_tome_worn() -> void:
	var defs: Dictionary = GameData.load_json("res://assets/data/items.json").get("equipment", {})
	var p := Profile.new(defs)
	p.from_dict({"version": 1, "bag": ["cloth_hat"], "worn": {"mage": {"head": "cloth_hat"}}, "given_starter": true}, "mage")
	if String(p.equipped("mage").get("tome", "")) != "worn_tome":
		failures.append("tome not worn: %s" % p.equipped("mage"))
	if p.bag.count("worn_tome") != 1:
		failures.append("tome not in the bag once: %s" % [p.bag])


func test_every_class_has_five_slots() -> void:
	var classes := GameData.load_json("res://assets/data/classes.json")
	for c: String in classes:
		if not c.begins_with("_"):
			var n: int = (classes[c].get("equip_slots", []) as Array).size()
			if n != 5:
				failures.append("%s has %d slots" % [c, n])
