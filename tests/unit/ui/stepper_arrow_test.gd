extends RefCounted
## Phone settings steppers (audit 2026-12-08): "◂" / "▸" were font glyphs, the ◂ smaller than the ▸ and both ~3 px
## under the button centre. The steppers now draw same-size triangles centred in the chip.

var failures: Array[String] = []


func test_step_arrows_mirror_and_centre() -> void:
	var size := Vector2(80, 64)
	for d in [-1, 1]:
		var pts: PackedVector2Array = MobileKit.step_arrow_points(size, d)
		var lo := pts[0]
		var hi := pts[0]
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		if ((lo + hi) / 2.0).distance_to(size / 2.0) > 0.5:
			failures.append("arrow %d box centre %s, chip centre %s" % [d, (lo + hi) / 2.0, size / 2.0])
		if hi - lo != Vector2(16, 20):
			failures.append("arrow %d size %s, want 16x20" % [d, hi - lo])


func test_no_phone_chip_uses_glyph_arrows() -> void:
	var dirs := ["res://src"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(d + "/" + f)
			for g: String in ["MobileKit.chip(\"◂\"", "MobileKit.chip(\"▸\"", "MobileKit.chip(\"◀\"", "MobileKit.chip(\"▶\""]:
				if src.contains(g):
					failures.append("%s/%s: phone arrow is a font glyph (%s), use MobileKit.arrow_chip" % [d, f, g])
