extends RefCounted
## Every character the game can show must exist in the UI font chain (the default
## font + UiFonts fallbacks). Desktop builds borrow missing glyphs from system
## fonts, the Web build cannot: "Chọn ải ▶" showed a box there (2026-11-18).

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _collect_gd(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect_gd(dir.path_join(d), out)


func _strings(v: Variant, out: Dictionary) -> void:
	if v is String:
		for c in String(v):
			out[c] = true
	elif v is Dictionary:
		for k: Variant in v:
			_strings(v[k], out)
	elif v is Array:
		for e: Variant in v:
			_strings(e, out)


func _covered(font: Font, ch: int) -> bool:
	if font.has_char(ch):
		return true
	for fb: Font in font.fallbacks:
		if _covered(fb, ch):
			return true
	return false


## Every character the game shows, from string literals in src/ and strings in assets/data.
func _shown_chars() -> Dictionary:
	var chars := {}
	# string literals in code (comments skipped: after a "#" outside quotes is rare
	# enough in this codebase that literals are taken from "..." spans only)
	var files: Array[String] = []
	_collect_gd("res://src", files)
	var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for path in files:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var code := line.strip_edges()
			if code.begins_with("#"):
				continue
			for m in re.search_all(line):
				for c in m.get_string(1):
					chars[c] = true
	for f in DirAccess.get_files_at("res://assets/data"):
		if f.ends_with(".json"):
			_strings(GameData.load_json("res://assets/data/" + f), chars)
	return chars


func test_every_shown_character_is_in_the_font_chain() -> void:
	UiFonts.install()
	var chars := _shown_chars()
	var font := ThemeDB.fallback_font
	var missing: Array[String] = []
	for c: String in chars:
		var code := c.unicode_at(0)
		if code < 32 or c == " ":
			continue
		if not _covered(font, code):
			missing.append("%s (U+%04X)" % [c, code])
	_check(missing.is_empty(), "glyphs missing from the UI font chain: %s" % ", ".join(missing))


## User 2026-12-05 ("font có nhiều chỗ bị lỗi"): "×" is not in VT323, the DejaVu fallback draws it high and small
## ("Đổi ×2" read as a raised X). Shown text uses VT323's own "x" instead.
func test_no_multiplication_sign_in_shown_text() -> void:
	var files: Array[String] = []
	_collect_gd("res://src", files)
	for f in DirAccess.get_files_at("res://assets/data"):
		if f.ends_with(".json"):
			files.append("res://assets/data".path_join(f))
	for path in files:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var code := lines[i].split("#")[0] if path.ends_with(".gd") else lines[i]
			if "×" in code:
				failures.append("%s:%d uses × (write x)" % [path, i + 1])


## Symbols drawn by the fallback today (2026-12-05), kept until the user decides how to replace them; a new one
## fails the test below.
const FALLBACK_OK := "←↑↓→▸▶◂▲▼✓♥⚔★✦⚗♣◆■"


## Plan 2026-12-05 A10 (user: "font có nhiều chỗ bị lỗi"): a glyph only the fallback has is drawn in another style,
## at another height ("×" sat high and small). Every shown character must be in the main pixel font itself.
func test_every_shown_character_is_in_the_main_font() -> void:
	UiFonts.install()
	var font: Font = ThemeDB.fallback_font.duplicate()
	font.fallbacks = [] as Array[Font]   # has_char also answers for the fallbacks
	var missing: Array[String] = []
	for c: String in _shown_chars():
		var code := c.unicode_at(0)
		if code < 32 or c == " " or font.has_char(code) or FALLBACK_OK.contains(c):
			continue
		missing.append("%s (U+%04X)" % [c, code])
	_check(missing.is_empty(), "drawn by the fallback font, not the pixel font: %s" % ", ".join(missing))
