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
const SUB_H := 36.0      # a 28 px line under the title (odds / milestone note) pushes the strips down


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
	var top := TOP
	if run.rarity != null:   # this level's card odds under the title, as on PC (design-web mobile-gaps levelup)
		var odds := UiKit.rarity_odds_row(run.rarity.level_weights(run.level), 28, 24.0)
		odds.alignment = BoxContainer.ALIGNMENT_BEGIN
		odds.add_theme_constant_override("separation", 26)
		odds.position = Vector2(M, 80)
		root.add_child(odds)
		top = TOP + SUB_H
	var sw := vp.x - 2 * M - RAIL_W - GAP
	var sh := (vp.y - top - 32.0 - GAP * 2) / 3.0
	var first: Button = null
	for i in ids.size():
		var b := _strip(p, run, i, ids[i], Vector2(sw, sh))
		b.position = Vector2(M, top + i * (sh + GAP))
		root.add_child(b)
		if first == null:
			first = b
	_rail(p, run, root, Rect2(vp.x - M - RAIL_W, top, RAIL_W, vp.y - top - 32.0))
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
			sub.add_child(shrink_label(" · ★ " + short_milestone(String(pv["milestone"])), 30, GOLD))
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


## The small buttons on top of a level-up rail: [name, level view]. Both the choice and the milestone rails show them
## (Android step 0, E3: the choice rail had no Nhân vật).
const TOP_ACTIONS := [["Ẩn bảng", "hidden"], ["Nhân vật", "character"]]


const PEEK_ACTIONS := [["Hiện thẻ", "hidden"], ["Nhân vật", "character"]]
const PEEK_H := 72.0


## The level-up hidden to look at the field, on a phone: no dim; a short note and "Hiện thẻ" / "Nhân vật" as rail
## buttons where "Ẩn bảng" / "Nhân vật" sit on the level-up (the PC strip's 18 px links were too small to touch).
static func show_peek(p: Control) -> Control:
	p.hide_all()
	p._palette(true)
	var run: Node = p.run
	var k := UiMode.panel_scale()
	var vp: Vector2 = p.get_viewport_rect().size
	var root := Control.new()
	root.scale = Vector2.ONE / k
	root.size = vp
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(root)
	p._box = root
	var col := VBoxContainer.new()
	col.position = Vector2(vp.x - M - RAIL_W, TOP + SUB_H)
	col.size = Vector2(RAIL_W, PEEK_H * 2 + GAP)
	col.add_theme_constant_override("separation", int(GAP))
	root.add_child(col)
	for a: Array in PEEK_ACTIONS:
		var view := String(a[1])
		var b := _button(String(a[0]), "", func() -> void: run.toggle_level_view(view), GOLD if view == "hidden" else Color("5a3e30"))
		b.custom_minimum_size.y = PEEK_H
		col.add_child(b)
	var note := _label("Đang xem chiến trường", 24, TEXT)
	note.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.06))
	note.add_theme_constant_override("outline_size", 8)
	note.position = Vector2(vp.x - M - RAIL_W, TOP + SUB_H + PEEK_H * 2 + GAP * 2)
	note.size = Vector2(RAIL_W, 40)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(note)
	return root


static func _top_actions(run: Node, col: Control) -> void:
	for a: Array in TOP_ACTIONS:
		var view := String(a[1])
		var b := _button(String(a[0]), "", func() -> void: run.toggle_level_view(view), Color("5a3e30"))
		b.custom_minimum_size.y = 72
		col.add_child(b)


static func _rail(p: Control, run: Node, root: Control, r: Rect2) -> void:
	var col := VBoxContainer.new()
	col.position = r.position
	col.size = r.size
	col.add_theme_constant_override("separation", int(GAP))
	root.add_child(col)
	_top_actions(run, col)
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


## The pause panel on a phone, same language as the level-up strips (user 2026-12-05: "làm hết"): Tiếp tục /
## Nhân vật / Cài đặt / Chơi lại / Về sảnh as a big column on the left, the cards taken as a scrolling list of
## strips on the right (icon, name, level), the build summary under it. Text >= 28 px.
static func show_pause(p: Control) -> Control:
	var run: Node = p.run
	var root := _frame(p, "Tạm dừng")
	var vp: Vector2 = root.size
	var col := VBoxContainer.new()
	col.position = Vector2(M, TOP)
	col.size = Vector2(380, vp.y - TOP - 32.0)
	col.add_theme_constant_override("separation", 16)
	root.add_child(col)
	var acts := [["Tiếp tục", func() -> void: run.resume()], ["Nhân vật", func() -> void: p.show_character()],
		["Cài đặt", func() -> void: p.show_settings()], ["Chơi lại", func() -> void: run.restart()],
		["Về sảnh", func() -> void: run.to_lobby()]]
	for a: Array in acts:
		var b := _button(String(a[0]), "", a[1], RAIL if a[0] != "Tiếp tục" else GOLD)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(b)
	var owned: Array = run.owned_upgrades()
	var x := M + 380 + 32
	var w := vp.x - x - M
	var head := _label("Thẻ đã chọn (%d)" % owned.size(), 36, GOLD)
	head.position = Vector2(x, TOP - 4)
	root.add_child(head)
	var bs: Array = run.build_summary(run.enemies.reactions if run.enemies != null else {})
	var st: Array = bs[0]
	var rs: Array = bs[1]
	var sum := _label("Gây ra: %s · Phản ứng: %s" % [", ".join(st) if not st.is_empty() else "chưa có",
		", ".join(rs) if not rs.is_empty() else "chưa có"], 28, MUTED)
	sum.position = Vector2(x, vp.y - 32.0 - 40.0)
	sum.size = Vector2(w, 40)
	sum.clip_text = true
	sum.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(sum)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(x, TOP + 48)
	scroll.size = Vector2(w, vp.y - TOP - 48 - 32 - 56)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	if owned.is_empty():
		list.add_child(_label("Chưa chọn thẻ nào.", 30, MUTED))
	for o: Dictionary in owned:
		list.add_child(_owned_strip(run, o, w - 24))
	col.get_child(0).call_deferred("grab_focus")
	return root


## The grey line under a taken card's name: "Chiêu · Cấp 5/5 · 57 · 0,54 s · vùng x1,30" (the numbers only for a
## skill, [param si] from run.skill_info()), or "Chỉ số · Cấp 2".
static func owned_sub(o: Dictionary, si: Dictionary) -> String:
	var mx := int(o["max"])
	var t := ("Chiêu" if o["skill"] else "Chỉ số") + " · " + (("Cấp %d/%d" % [o["level"], mx]) if mx <= 20 else ("Cấp %d" % o["level"]))
	if o["skill"] and si.has("damage"):
		t += " · " + skill_numbers(si)
	return t


## One card taken: icon, name, owned_sub and the whole first sentence, wrapped (not cut at "…"); the left band is
## gold for skills, blue for stats; the row grows with its text.
static func _owned_strip(run: Node, o: Dictionary, w: float) -> Control:
	var st := _style(Color("231a29"), RIM)
	st.content_margin_left = 32
	st.content_margin_right = 20
	st.content_margin_top = 10
	st.content_margin_bottom = 12
	var s := PanelContainer.new()
	s.custom_minimum_size = Vector2(w, 112)
	s.add_theme_stylebox_override("panel", st)
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	var band: Color = GOLD if o["skill"] else TIER["rare"]
	s.draw.connect(func() -> void: s.draw_rect(Rect2(0, 0, 12, s.size.y), band))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(row)
	var icon := TextureRect.new()
	icon.texture = run.icon_texture(String(o["id"]))
	icon.custom_minimum_size = Vector2(80, 80)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var si := {}
	if o["skill"]:
		for x: Dictionary in run.skill_info():
			if String(x.get("id", "")) == String(o["id"]):
				si = x
	col.add_child(_label(String(o["name"]), 40, TEXT))
	col.add_child(_label(owned_sub(o, si), 28, GOLD if not si.is_empty() else MUTED))
	var d := _label(first_sentence(String(o["desc"])), 28, MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = w - 32 - 20 - 80 - 20
	col.add_child(d)
	return s


## The dimmed phone frame every panel here starts from, with its title; set as p._box.
static func _frame(p: Control, title: String) -> Control:
	p.hide_all()
	p._palette(true)
	var k := UiMode.panel_scale()
	var vp: Vector2 = p.get_viewport_rect().size
	var root := ColorRect.new()
	root.color = Color(0.04, 0.02, 0.06, 0.82)
	root.scale = Vector2.ONE / k
	root.size = vp
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(root)
	p._box = root
	p._hud_shown(false)
	var t := _label(title, 52, GOLD)
	t.position = Vector2(M, 14)
	root.add_child(t)
	return root


## The character sheet on a phone (strip language): stats on the left (name, value; changed ones green), the
## passive, buffs and every card taken as strips on the right; Quay lại as a rail button at the top right.
static func show_character(p: Control) -> Control:
	var run: Node = p.run
	var root := _frame(p, "Nhân vật · %s · Cấp %d" % [run.class_data.get("name", ""), run.level])
	var vp: Vector2 = root.size
	var choosing: bool = run.state == run.State.LEVEL_UP
	var back := _button("Quay lại", "", func() -> void: run.toggle_level_view("character") if choosing else p.show_pause(), GOLD)
	back.position = Vector2(vp.x - M - RAIL_W, 12)
	back.size = Vector2(RAIL_W, 68)
	root.add_child(back)
	back.call_deferred("grab_focus")
	var left := _scroll(root, Rect2(M, TOP, 520, vp.y - TOP - 32.0))
	left.add_child(_label("Chỉ số", 36, GOLD))
	var bd: Dictionary = run.stat_breakdown()
	for key: String in p.CHARACTER_STATS:
		if bd.has(key) and (not bd[key]["parts"].is_empty() or not is_zero_approx(float(bd[key]["final"]))):
			var h := HBoxContainer.new()
			h.custom_minimum_size = Vector2(480, 48)
			var n := _label(String(run.STAT_LABEL.get(key, key)), 32, TEXT)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(n)
			h.add_child(_label(run._fmt_stat(key, float(bd[key]["final"])), 32, GAIN if not bd[key]["parts"].is_empty() else TEXT))
			left.add_child(h)
			var src := _label(stat_parts_line(run, key, bd[key]), 24, MUTED)   # the PC's "gốc · card · gear" chips
			src.custom_minimum_size = Vector2(480, 0)
			src.clip_text = true
			src.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			left.add_child(src)
	var x := M + 520 + 32
	var w := vp.x - x - M
	var right := _scroll(root, Rect2(x, TOP, w, vp.y - TOP - 32.0))
	var pv: Dictionary = run.passive()
	if not pv.is_empty():
		var ph := HBoxContainer.new()   # the passive's icon beside its name and text, as on the PC panel
		ph.add_theme_constant_override("separation", 20)
		var pic := TextureRect.new()
		pic.texture = run.icon_texture(String(pv.get("id", "")))
		pic.custom_minimum_size = Vector2(72, 72)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ph.add_child(pic)
		var pv_col := VBoxContainer.new()
		pv_col.add_theme_constant_override("separation", 2)
		ph.add_child(pv_col)
		pv_col.add_child(_label("Nội tại: %s" % pv.get("name", ""), 36, GOLD))
		var pd := _label(String(pv.get("desc", "")), 28, MUTED)
		pd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pd.custom_minimum_size.x = w - 30 - 72 - 20
		pv_col.add_child(pd)
		right.add_child(ph)
	if not run.buffs.active.is_empty():
		right.add_child(_label("Buff đang có", 36, GOLD))
		for id: String in run.buffs.active:
			var d: Dictionary = run.buff_def(id)
			right.add_child(_label("%s · còn %d s" % [d.get("name", id), ceili(run.buffs.time_left(id))], 30, TEXT))
	var skills: Array = run.skill_info()
	if not skills.is_empty():   # the PC's skill rows: real numbers and level pips
		right.add_child(_label("Chiêu thức", 36, GOLD))
		for si: Dictionary in skills:
			right.add_child(_skill_strip(run, si, w - 30))
	var owned: Array = run.owned_upgrades()
	right.add_child(_label("Thẻ đã chọn (%d)" % owned.size(), 36, GOLD))
	for o: Dictionary in owned:
		right.add_child(_owned_strip(run, o, w - 30))
	return root


## "gốc 20 · +30% · +35%": the base and each card / gear / buff share of one stat (PC chips, as text).
static func stat_parts_line(run: Node, key: String, b: Dictionary) -> String:
	var bits := ["gốc %s" % run._fmt_stat(key, float(b["base"]))]
	for part: Dictionary in b["parts"]:
		bits.append(("%+d%%" % roundi(float(part["mul"]) * 100.0)) if part.has("mul") else run.signed(float(part["add"])))
	if b.get("capped", false):
		bits.append("tối đa")
	return " · ".join(bits)


## "58 · 0,41 s · vùng x1,30 · x6 lần": one skill's real numbers (PC skill row, number chips).
static func skill_numbers(si: Dictionary) -> String:
	var t := "%d · %s s · vùng x%s" % [roundi(float(si["damage"])), ("%.2f" % float(si["cooldown"])).replace(".", ","), ("%.2f" % float(si["size"])).replace(".", ",")]
	if int(si.get("count", 1)) > 1:
		t += " · x%d lần" % int(si["count"])
	return t


## One skill of the character page: icon, name, level pips, the numbers line and the total change per stat.
static func _skill_strip(run: Node, si: Dictionary, w: float) -> Control:
	var s := Panel.new()
	s.custom_minimum_size = Vector2(w, 136)
	s.add_theme_stylebox_override("panel", _style(Color("231a29"), RIM))
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon := TextureRect.new()
	icon.texture = run.icon_texture(String(si["id"]))
	icon.position = Vector2(20, 28)
	icon.size = Vector2(80, 80)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(icon)
	var head := HBoxContainer.new()   # name then pips: laid out by the box (a label has no size before the tree)
	head.position = Vector2(120, 4)
	head.add_theme_constant_override("separation", 18)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(head)
	head.add_child(_label(String(si["name"]), 34, TEXT))
	var lv := int(si["level"])
	var mx := int(si["max"])
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(26 * mx, 20)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(func() -> void:
		for i in mx:
			var r := Rect2(i * 26, 0, 20, 20)
			pips.draw_rect(r, GOLD if i < lv else Color("3a2636"))
			pips.draw_rect(r, Color("5a3e30"), false, 2.0))
	head.add_child(pips)
	var num := _label(skill_numbers(si), 28, GOLD)
	num.position = Vector2(120, 48)
	s.add_child(num)
	var tot := {}
	for p: Dictionary in si.get("sources", []):
		var wh := String(p["what"])
		if wh in ["Sát thương", "Hồi chiêu", "Vùng"]:
			tot[wh] = float(tot.get(wh, 0.0)) + float(p.get("pct", 0.0))
	if tot.has("Hồi chiêu") and float(si.get("base_cooldown", 0.0)) > 0.0:   # the real change, after the cap
		tot["Hồi chiêu"] = (float(si["cooldown"]) / float(si["base_cooldown"]) - 1.0) * 100.0
	var mods := []
	for wh in ["Sát thương", "Hồi chiêu", "Vùng"]:
		if tot.has(wh):
			mods.append("%s %+d%%" % [wh, roundi(float(tot[wh]))])
	var m := _label(" · ".join(mods) if not mods.is_empty() else "Chưa có thẻ cộng thêm", 24, MUTED)
	m.position = Vector2(120, 90)
	m.size = Vector2(w - 140, 34)
	m.clip_text = true
	m.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.add_child(m)
	return s


## A label that may shrink to a few letters and ends in "…": the last part of a strip's sub-line, so a long
## milestone cannot widen the middle column past its clipping holder (04e-level-up-long-phone, 2026-12-08).
static func shrink_label(text: String, size: int, col: Color) -> Label:
	var l := _label(text, size, col)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 40
	return l


## A vertical scroll list at [param r] inside [param root]; returns the column to fill.
static func _scroll(root: Control, r: Rect2) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.position = r.position
	s.size = r.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	s.add_child(v)
	return v


## Skill pick / milestone pick on a phone: the same strips and rail as the level-up. Each item is
## {icon: Control, name, sub, line, key: [name, before, after] or [], pick: Callable}; more than three scroll.
static func show_choices(p: Control, title: String, items: Array, note := "") -> Control:
	var root := _frame(p, title)
	var top := TOP
	if note != "":   # e.g. milestones: "Chỉ có tác dụng trong trận này." under the title, as on PC
		var nl := _label(note, 28, Color("ff9a6a"))
		nl.position = Vector2(M, 80)
		root.add_child(nl)
		top = TOP + SUB_H
	var vp: Vector2 = root.size
	var sw := vp.x - 2 * M - RAIL_W - GAP
	var rows := clampi(items.size(), 3, 4)   # milestones offer 4 (milestones.json offer_count): all on screen
	var list: VBoxContainer
	if items.size() > 4:
		list = _scroll(root, Rect2(M, top, sw, vp.y - top - 32.0))
	else:   # they fit: no scroll container
		list = VBoxContainer.new()
		list.position = Vector2(M, top)
		list.size = Vector2(sw, vp.y - top - 32.0)
		root.add_child(list)
	list.add_theme_constant_override("separation", int(GAP))
	var sh := floorf((vp.y - top - 32.0 - GAP * (rows - 1)) / rows)
	var bar := 20.0 if items.size() > 4 else 0.0
	var first: Button = null
	for it: Dictionary in items:
		var b := _choice_strip(it, Vector2(sw - bar, sh))
		list.add_child(b)
		if first == null:
			first = b
	var col := VBoxContainer.new()
	col.position = Vector2(vp.x - M - RAIL_W, top)
	col.size = Vector2(RAIL_W, 160)
	col.add_theme_constant_override("separation", int(GAP))
	root.add_child(col)
	var run: Node = p.run
	_top_actions(run, col)
	if first != null:
		first.call_deferred("grab_focus")
	return root


static func _choice_strip(it: Dictionary, size: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", _style(Color("231a29"), RIM))
	b.add_theme_stylebox_override("hover", _style(Color("2e2234"), RIM))
	for st in ["focus", "pressed"]:
		b.add_theme_stylebox_override(st, _style(Color("33243a"), GOLD))
	var band := ColorRect.new()
	band.color = GOLD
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
	var ic: Control = it["icon"]
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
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
	var compact := size.y < 160.0   # four rows (milestones): name + one line "kind · what it does"
	mid.add_child(_label(String(it["name"]), 44 if compact else 48, TEXT))
	if not compact:
		mid.add_child(_label(String(it["sub"]), 30, GOLD))
	var line := _label((String(it["sub"]).get_slice(" · ", 0) + " · " if compact else "") + first_sentence(String(it["line"])), 30, MUTED)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.clip_text = true
	line.custom_minimum_size.x = 100
	mid.add_child(line)
	var key: Array = it.get("key", [])
	if not key.is_empty():
		var big := HBoxContainer.new()
		big.alignment = BoxContainer.ALIGNMENT_END
		big.custom_minimum_size.x = 260
		big.add_theme_constant_override("separation", 12)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		big.add_child(_label(String(key[1]), 56, TEXT))
		big.add_child(_label("→", 56, TEXT))
		big.add_child(_label(String(key[2]), 56, GAIN))
		row.add_child(big)
	b.set_meta("sfx", "card_pick")
	b.pressed.connect(it["pick"])
	return b
