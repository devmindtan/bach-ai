extends RefCounted
## User 2026-12-05: "sao không có chỗ nào để back về màn hình chính" — the phone lobby's top bar had no ◂, and a phone
## has no Esc, so the title screen (PC: the "Tiêu đề" ribbon / Esc) could not be reached. Every phone top bar gets a
## back action (the 4th argument of MobileKit.top_bar is not Callable()).

var failures: Array[String] = []


func test_every_phone_top_bar_has_a_back() -> void:
	var files: Array[String] = []
	_collect("res://src", files)
	var n := 0
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var at := text.find("MobileKit.top_bar(")
		while at != -1:
			n += 1
			var args := _args(text, at + "MobileKit.top_bar(".length())
			if args.size() < 4 or args[3].strip_edges() == "Callable()":
				var line := text.substr(0, at).count("\n") + 1
				if not path.ends_with("settings_panel.gd"):   # the settings page closes by its own ◂ (on_back)
					failures.append("%s:%d top_bar without a back" % [path, line])
			at = text.find("MobileKit.top_bar(", at + 1)
	if n == 0:
		failures.append("no MobileKit.top_bar calls found: the scan is broken")


## The top-level comma-separated arguments of a call whose "(" ends just before [param from].
static func _args(text: String, from: int) -> Array[String]:
	var out: Array[String] = []
	var depth := 0
	var cur := ""
	var i := from
	while i < text.length():
		var c := text[i]
		if c in "([{":
			depth += 1
		elif c in ")]}":
			if depth == 0:
				out.append(cur)
				return out
			depth -= 1
		elif c == "," and depth == 0:
			out.append(cur)
			cur = ""
			i += 1
			continue
		cur += c
		i += 1
	return out


static func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)


## A screen that leaves on ui_cancel (Esc) needs a touch way back too: it uses MobileKit's top bar or back button.
## Credits only had Esc (plan 2026-12-05 A5).
func test_esc_screens_have_a_touch_back() -> void:
	var files: Array[String] = []
	_collect("res://src/front", files)
	_collect("res://src/lobby", files)
	for path in files:
		if path.ends_with("/title.gd"):   # the root screen: its Esc only closes the settings page
			continue
		var text := FileAccess.get_file_as_string(path)
		if "is_action_pressed(\"ui_cancel\")" in text and "change_scene_to_file" in text \
				and not ("MobileKit.top_bar(" in text or "MobileKit.back_button(" in text):
			failures.append("%s leaves on Esc but has no touch back" % path)
