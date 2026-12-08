extends RefCounted
## Phone audit 2026-12-08: the dash card read "Bấm Space / Shift (tay cầm RB) để lướt…" on a phone. A card with
## "desc_mobile" shows it on a phone (GameData.for_device); every shown text naming a key has one.

var failures: Array[String] = []


func test_for_device_swaps_desc() -> void:
	var d := {"upgrades": [{"id": "dash", "desc": "Bấm Space", "desc_mobile": "Chạm nút Lướt"}, {"id": "x", "desc": "ok"}]}
	var ph: Dictionary = GameData.for_device(d.duplicate(true), true)
	if String(ph["upgrades"][0]["desc"]) != "Chạm nút Lướt" or String(ph["upgrades"][1]["desc"]) != "ok":
		failures.append("phone descs: %s" % ph)
	var pc: Dictionary = GameData.for_device(d.duplicate(true), false)
	if String(pc["upgrades"][0]["desc"]) != "Bấm Space":
		failures.append("PC desc changed: %s" % pc)


func test_key_descs_have_phone_text() -> void:
	for f in DirAccess.get_files_at("res://assets/data"):
		if not f.ends_with(".json"):
			continue
		var stack: Array = [GameData.load_json("res://assets/data/" + f)]
		while not stack.is_empty():
			var v: Variant = stack.pop_back()
			if v is Dictionary:
				var desc := String(v.get("desc", "")) if v.get("desc") is String else ""
				if (desc.contains("Bấm Space") or desc.contains("Shift")) and not v.has("desc_mobile"):
					failures.append("%s: %s names keys and has no desc_mobile" % [f, v.get("id", "?")])
				stack.append_array(v.values())
			elif v is Array:
				stack.append_array(v)
