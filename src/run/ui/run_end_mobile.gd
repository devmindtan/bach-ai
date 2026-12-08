class_name RunEndMobile
extends RefCounted
## The run-end panel on a phone, design-web mobile-runend direction 2 (user 2026-12-08: "2 có vẻ ok"): the result on
## the left (title, who / level / time, three numbers, what was earned as big chips), the tabbed skill table on the
## right with three columns (bar, damage, %), a tap on a row shows its hits / kills / DPS; Chơi lại / Về sảnh /
## Ải tiếp as big buttons under the table. Laid out in the 1560x720 phone frame, text >= 26 px.

const M := 48.0
const LEFT_W := 520.0
const BTN_H := 104.0
const ROW_H := 54.0
const NAME_W := 250.0
const DMG_W := 130.0
const PCT_W := 80.0
const TABS := {"dealt": "Gây ra", "taken": "Nhận vào", "heal": "Hồi máu", "time": "Theo thời gian"}


## Builds the panel over the run; [param p] is RunPanels, [param rr] the run result.
static func show(p: Control, won: bool, title: String, rr: Dictionary) -> Control:
	var run: Node = p.run
	p.hide_all()
	p._palette(true)
	var k := UiMode.panel_scale()
	var vp: Vector2 = p.get_viewport_rect().size   # as LevelUpMobile._frame: the 1/k scale undoes the panel layer's k
	var root := ColorRect.new()
	root.color = Color(0.04, 0.02, 0.06, 0.82)
	root.scale = Vector2.ONE / k
	root.size = vp
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(root)
	p._box = root
	p._hud_shown(false)
	var report: Array = run.damage_report()
	_left(p, root, won, title, rr, Rect2(M, 24, LEFT_W, vp.y - 48))
	var rx := M + LEFT_W + 24
	var right := MobileKit.panel(root, Rect2(rx, 24, vp.x - M - rx, vp.y - 24 - BTN_H - 24 - 24))
	_tabs(p, right, report)
	_buttons(run, root, won and bool(rr.get("next", false)), Rect2(rx, vp.y - 24 - BTN_H - 12, vp.x - M - rx, BTN_H))
	return root


static func _left(p: Control, root: Control, won: bool, title: String, rr: Dictionary, r: Rect2) -> void:
	var run: Node = p.run
	var pan := MobileKit.panel(root, r)
	var v := VBoxContainer.new()
	v.position = Vector2(28, 20)
	v.size = Vector2(r.size.x - 56, r.size.y - 40)
	v.add_theme_constant_override("separation", 0)
	pan.add_child(v)
	var t := MobileKit.label(title, 56 if title.length() <= 14 else 40, MobileKit.GOLD)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = v.size.x
	v.add_child(t)
	var c := int(run.clock)
	var who := String(run.playing_slot.name) if run.get("playing_slot") != null else String(run.class_data.get("name", ""))
	v.add_child(MobileKit.label("%s · cấp %d · %02d:%02d" % [who, run.level, c / 60, c % 60], 28, MobileKit.SOFT))
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	v.add_child(gap)
	for st in [["clock", "Thời gian", "%02d:%02d" % [c / 60, c % 60]], ["star", "Cấp", str(run.level)],
			["skull", "Quái hạ", str(run.enemies.total_kills)]]:
		v.add_child(MobileKit.row(String(st[0]), String(st[1]), String(st[2]), MobileKit.GOLD, 32))
	if bool(rr.get("endless_record", false)):
		v.add_child(MobileKit.label("Kỷ lục mới!", 30, MobileKit.GOLD))
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 14
	v.add_child(gap2)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	var cw := (v.size.x - 10) / 2.0
	var g3 := Control.new()
	g3.custom_minimum_size.y = 10
	v.add_child(g3)
	var gear := VBoxContainer.new()   # won gear: full width, framed in its rarity colour (web d2)
	gear.add_theme_constant_override("separation", 10)
	v.add_child(gear)
	var tiles: Array = p.end_tiles(won, rr)
	for i in tiles.size():
		var tl: Array = tiles[i]
		if i == tiles.size() - 1 and tiles.size() % 2 == 1:   # an odd last chip takes the full width ("Vàng giữ lại" fits)
			gear.add_child(_chip(String(tl[0]), String(tl[1]), String(tl[2]), MobileKit.CHIP_RIM, Vector2(v.size.x, 60)))
		else:
			grid.add_child(_chip(String(tl[0]), String(tl[1]), String(tl[2]), MobileKit.CHIP_RIM, Vector2(cw, 60)))
	for id: String in run.won_items:
		var d: Dictionary = run.profile.defs.get(id, {})
		var rim: Color = p.RARITY.get(String(d.get("rarity", "common")), MobileKit.TEXT)
		gear.add_child(_chip(String(d.get("icon", id)), String(d.get("name", id)), "", rim, Vector2(v.size.x, 60)))


## A reward chip: icon, the value, the name small on the right.
static func _chip(icon: String, value: String, name: String, rim: Color, size: Vector2) -> Control:
	var pc := Panel.new()
	pc.custom_minimum_size = size
	pc.add_theme_stylebox_override("panel", MobileKit.box(MobileKit.NODE, rim, 3))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := MobileKit.icon(icon, 36)
	ic.position = Vector2(14, (size.y - 36) / 2.0)
	pc.add_child(ic)
	var val := MobileKit.label(value, 30)
	val.position = Vector2(62, 0)
	val.size = Vector2(size.x - 74, size.y)
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val.clip_text = true
	pc.add_child(val)
	var font := val.get_theme_font("font")
	var need := 62.0 + font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 10.0 \
		+ font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 12.0
	if name != "" and need <= size.x:   # the name only when it fits beside the value ("Vàng giữ lại" ran over it)
		var nm := MobileKit.label(name, 24, MobileKit.SOFT)
		nm.position = Vector2(62, 0)
		nm.size = Vector2(size.x - 62 - 12, size.y)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pc.add_child(nm)
	return pc


static func _tabs(p: Control, pan: Control, report: Array) -> void:
	var run: Node = p.run
	var w := pan.size.x - 56
	var bar := HBoxContainer.new()
	bar.position = Vector2(28, 20)
	bar.size = Vector2(w, 72)
	bar.add_theme_constant_override("separation", 10)
	pan.add_child(bar)
	var body := Control.new()
	body.position = Vector2(28, 104)
	body.size = Vector2(w + 14, pan.size.y - 104 - 16)
	pan.add_child(body)
	var buttons: Array[Button] = []
	var pick := func(which: String) -> void:
		for ch in body.get_children():
			ch.queue_free()
		_view(p, body, which, report)
		for b in buttons:
			var on: bool = b.get_meta("view") == which
			b.add_theme_stylebox_override("normal", MobileKit.box(MobileKit.RIM if on else MobileKit.NODE, MobileKit.GOLD if on else MobileKit.CHIP_RIM, 3))
			b.add_theme_color_override("font_color", MobileKit.NODE if on else MobileKit.OFF)
	for v: String in TABS:
		var b := MobileKit.chip(String(TABS[v]), false, func() -> void: pass, 72, 26)
		b.set_meta("view", v)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: pick.call(v))
		bar.add_child(b)
		buttons.append(b)
	pick.call(String(run.end_tab) if String(run.end_tab) in TABS else "dealt")


## One tab's content in [param body] (panel coordinates, scrolls when long).
static func _view(p: Control, body: Control, which: String, report: Array) -> void:
	var run: Node = p.run
	if which == "time":
		var ch: Control = p._damage_chart(report, true)
		body.add_child(ch)
		return
	var list := MobileKit.scroll_list(body, Rect2(Vector2.ZERO, body.size), 0)
	if which == "dealt":
		var head := HBoxContainer.new()   # the same widths as a skill row: icon, name, bar, damage, %
		head.add_theme_constant_override("separation", 14)
		for c: Array in [["", 44.0], ["Chiêu", NAME_W], ["", -1.0], ["Sát thương", DMG_W], ["%", PCT_W]]:
			var l := MobileKit.label(String(c[0]), 26, MobileKit.OFF)
			if float(c[1]) < 0.0:
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				l.custom_minimum_size.x = float(c[1])
			if c[0] in ["Sát thương", "%"]:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			head.add_child(l)
		list.add_child(head)
		var top := maxf(1.0, float(report[0]["damage"])) if not report.is_empty() else 1.0
		for r: Dictionary in report:
			list.add_child(_skill_row(run, r, top, r == report[0]))
		for r: Dictionary in run.ledger_rows(run.enemies.bonus_by):   # the passive's indirect share
			list.add_child(MobileKit.label("Gián tiếp · %s: +%d" % [r["name"], roundi(float(r["value"]))], 28, MobileKit.GOLD))
		if report.is_empty():
			list.add_child(MobileKit.label("Chưa có", 30, MobileKit.OFF))
		return
	var groups: Array = [["Máu đã hồi", run.heal_by, Color("7ae07a")]]
	if which == "taken":
		groups = [["Sát thương nhận vào", run.taken_by, Color("ff8a8a")], ["Sát thương được giảm", run.reduced_by, Color("8ad0ff")]]
	for g: Array in groups:
		list.add_child(MobileKit.label(String(g[0]), 30, g[2]))
		var rows: Array = run.ledger_rows(g[1])
		if rows.is_empty():
			list.add_child(MobileKit.label("Chưa có", 28, MobileKit.OFF))
		for r: Dictionary in rows.slice(0, 6):
			list.add_child(MobileKit.row("", String(r["name"]), "%d (%d%%)" % [roundi(float(r["value"])), roundi(100.0 * float(r["share"]))], g[2], 30))


## A skill row: tap it to swap the bar for "Trúng · Hạ · DPS" (web d2).
static func _skill_row(run: Node, r: Dictionary, top: float, first: bool) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size.y = ROW_H
	b.focus_mode = Control.FOCUS_NONE
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0)
	line.border_color = MobileKit.PANEL_IN
	line.border_width_bottom = 2
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, line)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_right = -6   # the % stays off the row's edge (ui_audit EDGE_PAD)
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var ic := TextureRect.new()
	ic.texture = run.icon_texture(String(r.get("icon", r["id"])))
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var col := MobileKit.GOLD if first else MobileKit.TEXT
	var nm := MobileKit.label(String(r["name"]), 30, col)
	nm.custom_minimum_size.x = NAME_W
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(nm)
	var bar := Control.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y = 14
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frac := float(r["damage"]) / top
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), MobileKit.NODE)
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * frac, bar.size.y)), MobileKit.GOLD if first else MobileKit.RIM))
	h.add_child(bar)
	var more := MobileKit.label(UiKit.dec("Trúng %d · Hạ %d · %.1f DPS", [int(r["hits"]), int(r["kills"]), float(r["dps"])]), 26, MobileKit.SOFT)
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.clip_text = true
	more.visible = false
	h.add_child(more)
	var dmg := MobileKit.label(str(roundi(float(r["damage"]))), 30, col)
	dmg.custom_minimum_size.x = DMG_W
	dmg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dmg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(dmg)
	var pc := MobileKit.label("%d%%" % roundi(100.0 * float(r["share"])), 30, col)
	pc.custom_minimum_size.x = PCT_W
	pc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pc)
	b.pressed.connect(func() -> void:
		bar.visible = not bar.visible
		more.visible = not bar.visible)
	return b


static func _buttons(run: Node, root: Control, has_next: bool, r: Rect2) -> void:
	var gap := 16.0
	var plain := MobileKit.box(MobileKit.PANEL, MobileKit.RIM, 4)
	var on := MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 6)
	var bw := (r.size.x - 2 * gap) * 0.3 if has_next else (r.size.x - gap) / 2.0
	var x := r.position.x
	var again := MobileKit.button(Rect2(Vector2(x, r.position.y), Vector2(bw, r.size.y)), plain, on, func() -> void: run.restart())
	again.text = "Chơi lại"
	again.add_theme_font_size_override("font_size", 40)
	root.add_child(again)
	x += bw + gap
	var lobby := MobileKit.button(Rect2(Vector2(x, r.position.y), Vector2(bw, r.size.y)), plain, on, func() -> void: run.to_lobby())
	lobby.text = "Về sảnh"
	lobby.add_theme_font_size_override("font_size", 40)
	root.add_child(lobby)
	x += bw + gap
	if has_next:
		MobileKit.go_button(root, Rect2(Vector2(x, r.position.y), Vector2(r.end.x - x, r.size.y)), "Ải tiếp ▶", func() -> void: run.next_stage(), 48)
