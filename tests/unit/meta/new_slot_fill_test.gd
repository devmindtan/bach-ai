extends RefCounted
## Old saves load clean when a slot changes (the mage's Sách, added and dropped 2026-11-30).

var failures: Array[String] = []


func test_an_old_save_with_a_removed_item_loads_without_it() -> void:
	# the Sách slot was added then dropped the same day (user 2026-11-30): a save holding a tome loads clean
	var defs: Dictionary = GameData.load_json("res://assets/data/items.json").get("equipment", {})
	var p := Profile.new(defs)
	p.from_dict({"version": 1, "bag": ["cloth_hat", "worn_tome"], "worn": {"mage": {"head": "cloth_hat", "tome": "worn_tome"}},
		"given_starter": true}, "mage")
	if p.bag.has("worn_tome") or p.equipped("mage").has("tome"):
		failures.append("the removed tome survived the load: %s %s" % [p.bag, p.equipped("mage")])


func test_slot_counts_per_class() -> void:
	# knight, archer, assassin wear 5; the mage 4, its fifth slot's power folded into the staff (user 2026-11-30)
	var classes := GameData.load_json("res://assets/data/classes.json")
	for c: String in classes:
		if not c.begins_with("_"):
			var n: int = (classes[c].get("equip_slots", []) as Array).size()
			if n != (4 if c == "mage" else 5):
				failures.append("%s has %d slots" % [c, n])
