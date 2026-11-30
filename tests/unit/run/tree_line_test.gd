extends RefCounted
## Level-up cards remind the player of their card-tree points (upgrade plan C3, 2026-11-30).

var failures: Array[String] = []


func test_tree_line_counts_points_and_names_keystones() -> void:
	var ct := CardTree.load_default()
	var s := SlotStore.new_slot("t", "knight", {})
	if RunSheet.tree_line(ct, s, "blade_arc") != "":
		failures.append("an untouched tree gave a line")
	s.card_trees["blade_arc"] = {"keen": 3, "wide": 2, "bleed": 1, "heavy": 2, "fire": 1}
	var line := RunSheet.tree_line(ct, s, "blade_arc")
	var key_name := String(ct.node("blade_arc", "fire").get("name", "?"))   # the keystone bought above
	if not line.begins_with("Cây thẻ 9/12 điểm") or not line.contains(key_name):
		failures.append("line: %s" % line)
	if RunSheet.tree_line(ct, null, "blade_arc") != "":
		failures.append("no slot (a demo run) should give no line")
