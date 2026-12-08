class_name MobileKit
extends RefCounted
## The phone look, direction 1 "Thanh đáy" (design-web/games/bach-ai/screen-mobile-tabbar.html, specs/mobile.md,
## user 2026-12-05): dark lacquer panels with a gold rim, a top bar (back, title, purse, settings), a bottom tab bar
## of big icons, one big red "go" button bottom right. Sizes are the web frame's px (1560 x 720 = a 19.5:9 phone):
## text >= 26, touch >= 96. No key hints anywhere.

const BG := Color("17111c")
const BAR := Color("0f0a12")
const PANEL := Color("261a2a")
const PANEL_IN := Color("3a2636")
const RIM := Color("c8962a")
const CHIP_RIM := Color("5a3e30")
const GOLD := Color("ffd76a")
const TEXT := Color("f3e6c8")
const SOFT := Color("c8b8a8")
const ORANGE := Color("ff9a6a")
const OFF := Color("6a5a6a")
const RED := Color("c8361e")
const RED_DARK := Color("6a160e")
const NODE := Color("1d1420")
const MARGIN := 48.0   # safe edge (notch, round corners)
const TOP_H := 96.0
const TAB_H := 140.0


## A label in the game font, no shadow (lacquer is dark enough).
static func label(text: String, size: int, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A flat box: [param bg] with a [param width] px [param rim].
static func box(bg: Color, rim := RIM, width := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = rim
	s.set_border_width_all(width)
	return s


## A lacquer panel at [param r] (gold rim, a dark inner line like the web's inset shadow).
static func panel(parent: Control, r: Rect2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(PANEL))
	var inner := Panel.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 4
	inner.offset_top = 4
	inner.offset_right = -4
	inner.offset_bottom = -4
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0), PANEL_IN))
	p.add_child(inner)
	parent.add_child(p)
	return p


## An icon: a lobby / nav vector icon when res://assets/icons/lobby/<id>.svg exists, else the pixel icon.
static func icon(id: String, px: int) -> TextureRect:
	var path := "res://assets/icons/lobby/%s.svg" % id
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = UiKit.vector_texture(path, px)
		t.custom_minimum_size = Vector2(px, px)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t
	var p := UiKit.icon(id, float(px))
	p.custom_minimum_size = Vector2(px, px)
	return p


## A transparent button over [param r] with [param normal] / [param on] (hover, focus, pressed) boxes.
static func button(r: Rect2, normal: StyleBox, on: StyleBox, cb: Callable) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("disabled", normal)
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, on)
	b.pressed.connect(cb)
	return b


## The top bar: ◂ back (when [param back] is valid), the title, the purse chips ([icon, value] pairs) and the
## settings gear, as big as a chip (user 2026-12-05).
static func top_bar(parent: Control, w: float, title: String, back: Callable, purse: Array, settings: Callable) -> void:
	var bar := Panel.new()
	bar.size = Vector2(w, TOP_H)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := box(BAR, RIM, 0)
	bs.border_width_bottom = 4
	bar.add_theme_stylebox_override("panel", bs)
	parent.add_child(bar)
	var x := MARGIN
	if back.is_valid():
		back_button(parent, Vector2(x, 8), back)
		x += 96 + 24
	var t := label(title, 52, GOLD)
	t.position = Vector2(x, 0)
	t.size = Vector2(0, TOP_H)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(t)
	if settings.is_valid():   # the settings page itself has no gear
		var gear := button(Rect2(w - MARGIN - 64, 16, 64, 64), box(PANEL, CHIP_RIM, 3), box(PANEL_IN, GOLD, 3), settings)
		var gi := icon("nav_settings", 40)
		gi.position = Vector2(12, 12)
		gi.size = Vector2(40, 40)
		gear.add_child(gi)
		parent.add_child(gear)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	for p: Array in purse:
		var chip := PanelContainer.new()
		var cs := box(PANEL, CHIP_RIM, 3)
		cs.content_margin_left = 16
		cs.content_margin_right = 16
		chip.add_theme_stylebox_override("panel", cs)
		chip.custom_minimum_size = Vector2(0, 64)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		if p.size() > 2:
			Tip.attach(chip, String(p[2]))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(icon(String(p[0]), 40))
		var v := label(String(p[1]), 34)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		chip.add_child(h)
		row.add_child(chip)
	var rw := row.get_combined_minimum_size().x
	row.position = Vector2(w - MARGIN - 64 - 24 - rw, 16)
	row.size = Vector2(rw, 64)


## The ◂ back button of the top bar (96x80) at [param pos]; also on its own where a screen has no top bar (credits).
## The arrow is a drawn triangle centred in the button: the ◂ font glyph sat off its cell (user 2026-12-08).
static func back_button(parent: Control, pos: Vector2, back: Callable) -> Button:
	var bb := button(Rect2(pos, Vector2(96, 80)), box(PANEL_IN), box(PANEL_IN, GOLD), back)
	var arrow := Control.new()
	arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void: arrow.draw_colored_polygon(back_arrow_points(arrow.size), GOLD))
	bb.add_child(arrow)
	bb.set_meta("mk_back", true)   # overlay_back finds it
	parent.add_child(bb)
	return bb


## Catches Esc / the Android back on a phone overlay page ([param page], built with top_bar) and presses the page's
## own ◂: with the page up, the screen under it is hidden and its back handler skips (audit 2026-12-08).
static func overlay_back(page: Control) -> Node:
	var c := BackCatcher.new()
	c.page = page
	page.add_child(c)
	return c


class BackCatcher:
	extends Node
	var page: Control

	func _unhandled_input(event: InputEvent) -> void:
		if not event.is_action_pressed("ui_cancel") or page == null or not page.is_visible_in_tree() and page.is_inside_tree():
			return
		for n in page.find_children("*", "Button", true, false):
			if n.has_meta("mk_back"):
				if is_inside_tree():
					get_viewport().set_input_as_handled()
				(n as Button).pressed.emit()
				return


## The back arrow's triangle in a button of [param size], pointing left, its box centred (28 px tall, 24 wide).
static func back_arrow_points(size: Vector2) -> PackedVector2Array:
	var c := (size / 2.0).round()
	return PackedVector2Array([c + Vector2(-12, 0), c + Vector2(12, -14), c + Vector2(12, 14)])


## A stepper chip's triangle in a chip of [param size]: [param dir] -1 points left, 1 right; 16x20, its box centred
## (font glyphs ◂ ▸ differ in size and sit low in their cell).
static func step_arrow_points(size: Vector2, dir: int) -> PackedVector2Array:
	var c := (size / 2.0).round()
	return PackedVector2Array([c + Vector2(8 * dir, 0), c + Vector2(-8 * dir, -10), c + Vector2(-8 * dir, 10)])


## A chip with a drawn [param dir] arrow (-1 left, 1 right) instead of a glyph.
static func arrow_chip(dir: int, cb: Callable, h := 72) -> Button:
	var b := chip("", false, cb, h)
	var a := Control.new()
	a.set_anchors_preset(Control.PRESET_FULL_RECT)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func() -> void:
		a.draw_colored_polygon(step_arrow_points(a.size, dir), GOLD if b.has_focus() or b.is_hovered() else TEXT))
	b.focus_entered.connect(a.queue_redraw)
	b.focus_exited.connect(a.queue_redraw)
	b.mouse_entered.connect(a.queue_redraw)
	b.mouse_exited.connect(a.queue_redraw)
	b.add_child(a)
	return b


## The bottom tab bar, [param tabs] = [icon, name, open, action]; it spans [param w] (the go button sits right of
## it). Returns the tab buttons.
static func tab_bar(parent: Control, vp: Vector2, w: float, tabs: Array) -> Array[Button]:
	var bar := Panel.new()
	bar.position = Vector2(0, vp.y - TAB_H)
	bar.size = Vector2(w, TAB_H)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := box(BAR, RIM, 0)
	bs.border_width_top = 4
	bar.add_theme_stylebox_override("panel", bs)
	parent.add_child(bar)
	var out: Array[Button] = []
	var tw := (w - MARGIN) / float(tabs.size())
	var on := StyleBoxFlat.new()
	on.bg_color = PANEL_IN
	on.border_color = GOLD
	on.border_width_bottom = 8
	for k in tabs.size():
		var t: Array = tabs[k]
		var open := bool(t[2])
		var b := button(Rect2(MARGIN + k * tw, vp.y - TAB_H + 4, tw, TAB_H - 4), StyleBoxEmpty.new(), on,
			t[3] if open else (t[4] if t.size() > 4 else func() -> void: pass))   # locked: [4] says why
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := icon(String(t[0]), 64)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ic)
		var l := label(String(t[1]), 30, TEXT if open else OFF)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		if not open:
			ic.modulate = Color(0.45, 0.45, 0.45)
		else:
			b.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", GOLD))
			b.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", TEXT))
		b.add_child(col)
		parent.add_child(b)
		out.append(b)
	return out


## The big red action button at [param r] ("Lên đường ▸", "Vào trận ▸").
static func go_button(parent: Control, r: Rect2, text: String, cb: Callable, font := 56) -> Button:
	var n := box(RED, GOLD, 6)
	n.shadow_color = RED_DARK
	n.shadow_size = 0
	n.shadow_offset = Vector2(0, 8)
	var h := box(Color("e04a2a"), GOLD, 6)
	var b := button(r, n, h, cb)
	b.text = text
	b.add_theme_font_size_override("font_size", font)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("fff4d0"))
	parent.add_child(b)
	return b


## A full-screen lacquer background under everything.
static func background(parent: Control, vp: Vector2) -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = vp
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)


## A vertical list inside [param panel] at [param r] (panel coordinates) that scrolls by touch when it is taller.
static func scroll_list(panel: Control, r: Rect2, gap := 8) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.position = r.position
	sc.size = r.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12   # a tap on a row is not a scroll
	panel.add_child(sc)
	var pad := MarginContainer.new()   # room for the scroll bar (it drew over the right column, 2026-11-26)
	pad.add_theme_constant_override("margin_right", 22)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", gap)
	pad.add_child(v)
	return v


## A ledger row: optional icon, the name, the value right (in [param col]), a dim rule under it.
static func row(icon_id: String, name: String, value: String, col := GOLD, font := 30) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.custom_minimum_size = Vector2(0, 44)
	if icon_id != "":
		h.add_child(icon(icon_id, 36))
	var k := label(name, font)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(k)
	var val := label(value, font, col)
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(val)
	v.add_child(h)
	var rule := ColorRect.new()
	rule.color = CHIP_RIM
	rule.custom_minimum_size = Vector2(0, 2)
	v.add_child(rule)
	return v


## Wrapped body text, [param w] wide.
static func para(text: String, w: float, font := 28, col := TEXT) -> Label:
	var l := label(text, font, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	return l


## A chip / segment button ([param on] = gold), 64+ px high: tabs, filters, modes.
static func chip(text: String, on: bool, cb: Callable, h := 72, font := 30, enabled := true) -> Button:
	var n := box(RIM if on else PANEL, GOLD if on else CHIP_RIM, 3)
	var o := box(PANEL_IN, GOLD, 3)
	for s: StyleBoxFlat in [n, o]:   # text never touches the rim
		s.content_margin_left = 16
		s.content_margin_right = 16
	var b := button(Rect2(), n, o, cb)
	b.text = text
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", font)
	var fc := NODE if on else (TEXT if enabled else OFF)
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_disabled_color", OFF)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, fc if on else GOLD)
	b.disabled = not enabled
	return b


## A second action beside the red one: lacquer with a gold rim.
static func action(text: String, cb: Callable, h := 96, font := 34) -> Button:
	var b := button(Rect2(), box(PANEL_IN, RIM, 4), box(PANEL_IN, GOLD, 4), cb)
	b.text = text
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_disabled_color", OFF)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, GOLD)
	return b


## An item / icon cell, [param px] square: dark box, [param rim] frame (rarity), the icon centred.
static func cell(icon_id: String, px: float, rim: Color, cb: Callable, on := false) -> Button:
	var b := button(Rect2(), box(PANEL_IN if on else NODE, GOLD if on else rim, 6 if on else 4), box(PANEL_IN, GOLD, 6), cb)
	b.custom_minimum_size = Vector2(px, px)
	if icon_id != "":
		var ic := UiKit.icon(icon_id, px * 0.75)
		var s := ic.custom_minimum_size
		ic.position = (Vector2(px, px) - s) * 0.5
		ic.size = s
		b.add_child(ic)
	return b


## The settings page over a phone screen ([param root]); [param closed] runs when it shuts.
static func settings(root: Control, closed := Callable()) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	UiKit.dim(center)
	center.add_child(SettingsPanel.build_journal(func() -> void:
		center.queue_free()
		if closed.is_valid():
			closed.call()))
