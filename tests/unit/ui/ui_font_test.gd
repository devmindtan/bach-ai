extends RefCounted
## Plan 2026-12-03 V6 (user picked VT323, 2026-12-04): every screen uses the one pixel font with Vietnamese marks.

var failures: Array[String] = []


func test_ui_default_font_is_the_pixel_font_with_vietnamese_marks() -> void:
	UiFonts.install()
	var f := ThemeDB.fallback_font
	var name := f.get_font_name() if f != null else ""
	if name != "VT323":
		failures.append("default UI font is %s, not VT323" % name)
	for ch in "ẶẪỰđơư":
		if f == null or not f.has_char(ch.unicode_at(0)):
			failures.append("VT323 lacks %s" % ch)


func test_controls_use_the_pixel_font_through_the_default_theme() -> void:
	UiFonts.install()
	var t := ThemeDB.get_default_theme()
	var f := t.default_font if t != null else null
	if f == null or f.get_font_name() != "VT323":
		failures.append("default theme font is %s, not VT323" % (f.get_font_name() if f != null else "none"))
