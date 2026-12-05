class_name LevelUpMobile
extends RefCounted
## The level-up panel on a phone, design-web mobile-levelup direction 3 "Dải ngang" (user 2026-12-05 chose it):
## three wide strips (tap one to take it), the key change in big numbers, Ẩn bảng / Đổi / Loại / Bỏ qua as a rail
## on the right under the thumb. Laid out in the 1560x720 phone frame, text >= 28 px, no white focus frame.

const GOLD := Color("ffd76a")
const TEXT := Color("f3e6c8")
const MUTED := Color("d8c8b0")
const GAIN := Color("7ae07a")
const RIM := Color("3a2a3e")
const RAIL := Color("c8962a")
const TIER := {"common": Color("9a9a9a"), "rare": Color("4a90e0"), "epic": Color("b060e8"), "legendary": Color("f0b030")}
const M := 48.0          # side margin
const TOP := 92.0        # strips start under the title
const GAP := 20.0
const RAIL_W := 260.0


## The stat line shown big: the first one that changes ([name, before, after]); the first line when none does.
static func key_line(lines: Array) -> Array:
	for l: Array in lines:
		if String(l[1]) != String(l[2]):
			return l
	return lines[0] if not lines.is_empty() else []


## The first sentence of a card's description (the strip has room for one line).
static func first_sentence(desc: String) -> String:
	var i := desc.find(". ")
	return desc if i < 0 else desc.substr(0, i + 1)


## "Bậc II · hình mới · Thêm: Chảy máu" -> "Bậc II · Thêm: Chảy máu": the strip's second line has one line of room.
static func short_milestone(m: String) -> String:
	return m.replace(" · hình mới", "")


## Builds the panel over the run into [param p] (RunPanels); returns the root it set as p._box.
static func show(p: Control, ids: Array[String], title: String) -> Control:
	var run: Node = p.run
	var k := UiMode.panel_scale()
	var vp: Vector2 = p.get_viewport_rect().size
	var root := ColorRect.new()
	root.color = Color(0.04, 0.02, 0.06, 0.72)
	root.scale = Vector2.ONE / k   # RunPanels draws k times bigger on a phone; this frame is the real one
	root.size = vp
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(root)
	p._box = root
	p._hud_shown(false)
	var t := _label(title.replace("Chọn một", "Chạm một dải để chọn"), 52, GOLD)
	t.position = Vector2(M, 14)
	root.add_child(t)
	var sw := vp.x - 2 * M - RAIL_W - GAP
	var sh := (vp.y - TOP - 32.0 - GAP * 2) / 3.0
	var first: Button = null
	for i in ids.size():
		var b := _strip(p, run, i, ids[i], Vector2(sw, sh))
		b.position = Vector2(M, TOP + i * (sh + GAP))
		root.add_child(b)
		if first == null:
			first = b
	_rail(p, run, root, Rect2(vp.x - M - RAIL_W, TOP, RAIL_W, vp.y - TOP - 32.0))
	if first != null:
		first.call_deferred("grab_focus")   # keys still work; the focus frame is the strip's own gold rim
	return root


static func _strip(p: Control, run: Node, i: int, id: String, size: Vector2) -> Button:
	var u: Dictionary = run.upgrade(id)
	var filler := String(u.get("kind", "")) == "filler"
	var pv: Dictionary = {} if filler else run.upgrade_preview(id)
	var tier := String(u.get("rarity", "common"))
	var tc: Color = TIER.get(tier, TIER["common"])
	var b := Button.new()
	b.size = size
	b.focus_mode = Control.FOCUS_ALL
	var edge := Color("ff6a5a") if p.banish_mode else RIM
	b.add_theme_stylebox_override("normal", _style(Color("231a29"), edge))
	b.add_theme_stylebox_override("hover", _style(Color("2e2234"), edge))
	for st in ["focus", "pressed"]:
		b.add_theme_stylebox_override(st, _style(Color("33243a"), GOLD))
	var band := ColorRect.new()
	band.color = tc
	band.position = Vector2.ZERO
	band.size = Vector2(12, size.y)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(band)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 40
	row.offset_right = -28
	row.add_theme_constant_override("separation", 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var icon := TextureRect.new()
	icon.texture = run.icon_texture(id)
	icon.custom_minimum_size = Vector2(104, 104)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	# the middle column takes what is left and clips: a long "Cấp 1 → 2 · ★ Bậc II · hình mới" pushed the big
	# numbers past the strip (shot 2026-12-05)
	var hold := Control.new()
	hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hold.clip_contents = true
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hold)
	var mid := VBoxContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 2)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(mid)
	mid.add_child(_label(String(u.get("name", id)), 48, TEXT))
	if not filler:
		var lv: int = pv["level"]
		var sub := HBoxContainer.new()
		sub.add_theme_constant_override("separation", 0)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.add_child(_label(("Chiêu" if u.get("kind") == "skill" else "Chỉ số") + " · " + String(UiKit.RARITY_NAME.get(tier, "")), 30, tc))
		sub.add_child(_label(" · " + ("Mới" if lv == 0 else "Cấp %d → %d" % [lv, lv + 1]), 30, TEXT))
		if String(pv["milestone"]) != "":
			sub.add_child(_label(" · ★ " + short_milestone(String(pv["milestone"])), 30, GOLD))
		mid.add_child(sub)
	var line := _label(first_sentence(String(u.get("desc", ""))), 30, MUTED)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.clip_text = true
	line.custom_minimum_size.x = 100
	mid.add_child(line)
	var key: Array = [] if filler else key_line(pv["lines"])
	if not key.is_empty():
		var right := VBoxContainer.new()
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		right.custom_minimum_size.x = 260
		right.add_theme_constant_override("separation", 0)
		right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kn := _label(String(key[0]), 34, TEXT)
		kn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(kn)
		var big := HBoxContainer.new()
		big.alignment = BoxContainer.ALIGNMENT_END
		big.add_theme_constant_override("separation", 12)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		big.add_child(_label(String(key[1]), 56, TEXT))
		big.add_child(_label("→", 56, TEXT))
		big.add_child(_label(String(key[2]), 56, GAIN if key[1] != key[2] else TEXT))
		right.add_child(big)
		row.add_child(right)
	b.set_meta("sfx", "card_pick")
	b.pressed.connect(func() -> void:
		if p.banish_mode:   # Loại: this card leaves the deck instead of being taken
			p.banish_mode = false
			run.banish(i)
		else:
			run.choose(i))
	return b


static func _rail(p: Control, run: Node, root: Control, r: Rect2) -> void:
	var col := VBoxContainer.new()
	col.position = r.position
	col.size = r.size
	col.add_theme_constant_override("separation", int(GAP))
	root.add_child(col)
	var hide := _button("Ẩn bảng", "", func() -> void: run.toggle_level_view("hidden"), Color("5a3e30"))
	hide.custom_minimum_size.y = 72
	col.add_child(hide)
	var gold := int(run.cfg.get("level_actions", {}).get("skip_gold", 0))
	for a: Array in [["Đổi", "x%d" % run.rerolls, run.rerolls, func() -> void: run.reroll()],
			[("Chọn dải để loại" if p.banish_mode else "Loại"), "x%d" % run.banishes, run.banishes, func() -> void: p.toggle_banish()],
			["Bỏ qua", "x%d · +%d vàng" % [run.skips, gold], run.skips, func() -> void: run.skip_level()]]:
		var b := _button(String(a[0]), String(a[1]), a[3], RAIL)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.disabled = int(a[2]) <= 0
		col.add_child(b)


## A rail button: the name in 36 px, its charges under it in 28 px gold.
static func _button(name: String, note: String, cb: Callable, edge: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("2a1f2e") if st != "hover" else Color("362840")
		s.border_color = edge if st != "disabled" else RIM
		s.set_border_width_all(4)
		b.add_theme_stylebox_override(st, s)
	b.pressed.connect(cb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var n := _label(name, 36, TEXT)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	if note != "":
		var c := _label(note, 28, GOLD)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(c)
	return b


## A strip frame: dark fill, a 4 px rim; the tier's band on the left is a ColorRect over it (one colour per box).
static func _style(bg: Color, rim: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = rim
	s.set_border_width_all(4)
	return s


static func _label(s: String, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
