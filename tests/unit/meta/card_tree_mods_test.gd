extends RefCounted
## Keystones change how a skill works (card tree "mods", upgrade plan A1, 2026-11-30).

var failures: Array[String] = []


func test_bought_keystone_mods_merge_and_unbought_do_not_count() -> void:
	var ct := CardTree.load_default()
	var s := SlotStore.new_slot("t", "mage", {})
	if not ct.mods(s, "fireball").is_empty():
		failures.append("an empty tree has mods")
	var big := ""
	for n: Dictionary in ct.tree("fireball")["nodes"]:
		if n.get("mods", {}).has("count_set"):
			big = String(n["id"])
	s.card_trees["fireball"] = {big: 1}
	var m := ct.mods(s, "fireball")
	if int(m.get("count_set", 0)) != 1 or not m.has("zone"):
		failures.append("Thiên thạch lớn should fold to one cast and leave a zone: %s" % m)


func test_every_keystone_but_the_dash_and_mark_changes_a_mechanic_or_numbers() -> void:
	var ct := CardTree.load_default()
	for card: String in ct.data["cards"]:
		for n: Dictionary in ct.tree(card)["nodes"]:
			if bool(n.get("keystone", false)) and n.get("mods", {}).is_empty() and n.get("effects", {}).is_empty() and not card in ["dash", "hunter_mark"]:
				failures.append("%s.%s does nothing" % [card, n["id"]])


func test_a_fold_into_one_keystone_never_follows_the_extra_cast_node() -> void:
	# 2026-11-30: Gộp lớn sat after Chém đôi (+1 cast), wasting that node
	var ct := CardTree.load_default()
	for card: String in ct.data["cards"]:
		var nodes: Array = ct.tree(card)["nodes"]
		for n: Dictionary in nodes:
			if not n.get("mods", {}).has("count_set"):
				continue
			for r: String in n.get("requires", []):
				for m: Dictionary in nodes:
					if m["id"] == r and m.get("effects", {}).has("skill_count." + card):
						failures.append("%s.%s folds casts after %s adds one" % [card, n["id"], r])
