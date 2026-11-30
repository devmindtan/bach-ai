extends RefCounted
## The UI font is unhinted (user 2026-11-30): hinted glyphs snap to whole pixels at the drawn size, so in a window
## that scales the view by a fraction text drew wider than its layout and ran into the next column.

var failures: Array[String] = []


func test_ui_font_and_fallbacks_are_unhinted() -> void:
	UiFonts.install()
	var base := ThemeDB.fallback_font
	for f: Font in [base] + Array(base.fallbacks):
		if f is FontFile and (f as FontFile).hinting != TextServer.HINTING_NONE:
			failures.append("%s is hinted" % f.resource_path)
		elif f is SystemFont and (f as SystemFont).hinting != TextServer.HINTING_NONE:
			failures.append("system font is hinted")
