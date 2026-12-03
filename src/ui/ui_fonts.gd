class_name UiFonts
extends RefCounted
## Bundled fallback fonts for the UI. The default font lacks some symbols the game
## shows (▶, ★, ◆, …); desktop builds borrowed them from system fonts but the Web
## build has none, so they rendered as boxes. install() appends the bundled fonts
## as fallbacks of the engine default font, the same on every platform.
## Test: tests/unit/ui/glyph_coverage_test.gd.

## The UI font of every screen (plan V6, user 2026-12-04): a pixel font with all Vietnamese marks. OFL licence:
## assets/credits/font-vt323.txt. The title logo BÁCH ẢI is drawn pixel by pixel (title.gd), not with this font.
const MAIN := "res://assets/fonts/VT323-Regular.ttf"
const FALLBACKS := ["res://assets/fonts/DejaVuSans.ttf"]   # Bitstream Vera licence: assets/credits/font-dejavu-sans.txt


## Adds the bundled fallbacks once (Prefs calls it at start).
static func install() -> void:
	var base := ThemeDB.fallback_font
	var main := load(MAIN) as Font
	if main != null and base != main:
		if base != null and not main.fallbacks.has(base):
			main.fallbacks = [base] as Array[Font]
		ThemeDB.fallback_font = main
		base = main
	var theme := ThemeDB.get_default_theme()   # Controls read the default theme's font, not fallback_font
	if main != null and theme != null and theme.default_font != main:
		theme.default_font = main
	if base == null:
		return
	var list: Array[Font] = base.fallbacks.duplicate()
	for path: String in FALLBACKS:
		var f := load(path) as Font
		if f != null and not list.has(f):
			list.append(f)
	base.fallbacks = list
	# no hinting: hinted glyphs snap to whole pixels at the rendered size, so in a window that scales the view by a
	# fraction a line drew wider than its measured layout and ran into the next column (user 2026-11-30, the stats
	# appendix at ~1280x692). Unhinted, the width scales with the view and layout and drawing agree.
	for fnt: Font in [base] + list:
		if fnt is FontFile:
			(fnt as FontFile).hinting = TextServer.HINTING_NONE
		elif fnt is SystemFont:
			(fnt as SystemFont).hinting = TextServer.HINTING_NONE
