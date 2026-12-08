extends RefCounted
## Decimals the player reads use a comma (user 2026-12-08: "dấu phẩy đi").
## Every "%.Nf" in UI code must go through .replace(".", ",") or UiKit.dec; log/print lines are exempt.

var failures: Array[String] = []

const DIRS := ["res://src/front", "res://src/lobby", "res://src/run/ui", "res://src/ui", "res://src/run"]
const SKIP_FILES := ["run_debug.gd"]   # the F3 debug overlay is for developers


func test_ui_decimals_use_a_comma() -> void:
	var fmt := RegEx.create_from_string("%[+0-9-]*\\.[1-9]f")
	var bad: Array[String] = []
	for dir: String in DIRS:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd") or f in SKIP_FILES:
				continue
			var lines := FileAccess.get_file_as_string(dir + "/" + f).split("\n")
			for i in lines.size():
				var l := lines[i]
				if fmt.search(l) == null or l.strip_edges().begins_with("#"):
					continue
				if "print(" in l or "printerr(" in l or "log_level(" in l or "UiKit.dec(" in l or "replace(\".\", \",\")" in l:
					continue
				bad.append("%s:%d %s" % [f, i + 1, l.strip_edges()])
	for b in bad:
		failures.append("decimal shown with a dot: " + b)


func test_dec_formats_with_a_comma() -> void:
	for c in [[UiKit.dec("x%.2f", 1.5), "x1,50"], [UiKit.dec("%.1f s", [2.5]), "2,5 s"]]:
		if c[0] != c[1]:
			failures.append("UiKit.dec gave %s, want %s" % c)


func test_data_text_decimals_use_a_comma() -> void:
	var re := RegEx.create_from_string("\"(desc|desc_mobile|text|name|hint|note|tip)[a-z_]*\": *\"[^\"]*[0-9]\\.[0-9][^\"]*\"")
	for f in DirAccess.get_files_at("res://assets/data"):
		if not f.ends_with(".json") or f == "gameplay_rules.json":   # gameplay_rules is a developer note
			continue
		for m in re.search_all(FileAccess.get_file_as_string("res://assets/data/" + f)):
			failures.append("%s: %s" % [f, m.get_string()])
