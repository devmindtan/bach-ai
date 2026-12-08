extends Node2D
## The card-tree screen (design/ux/card-tree.md, rules in design/skill-tree-v2.md §3, §5): the nodes of
## one skill card on a grid joined by edges (lit once the parent is learned); each node a round button
## with the card's icon and its change glyph in the corner, rank "r/max" below; learned nodes bright and
## gold, unlearned dark (Diablo IV contrast note); keystones bigger. The viewed node on the right: name,
## rank, text, why it cannot be learned yet, the Mảnh thẻ cost and "Học"; "Đặt lại thẻ" refunds all.
## Esc goes back to the deck screen.
##
## Command line (after `--`), for shots: --card=<id>, --node-view=<node id>.

const DECK_SCENE := "res://src/front/deck.tscn"
const RIGHT_PAGE := Rect2(660, 74, 470, 572)

var _slot: Slot
var _trees: CardTree
var _card := ""
var _card_def := {}
var _view := ""
var _reset_armed := false   # Đặt lại thẻ asks once more
var _layer: CanvasLayer


func _ready() -> void:
	Sfx.music("menu")
	var prefs := Prefs.current()
	if prefs.is_fixed():
		prefs.ensure_preview_slot()
	elif prefs.active_slot == null:
		prefs.ensure_slots()
	_slot = prefs.active_slot
	_trees = CardTree.load_default()
	_card = prefs.card_target
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--card="):
			_card = a.get_slice("=", 1)
		elif a.begins_with("--node-view="):
			_view = a.get_slice("=", 1)
	if _slot == null or _trees.tree(_card).is_empty():
		get_tree().change_scene_to_file.call_deferred(DECK_SCENE)
		return
	var cls: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
	for u: Dictionary in GameData.load_json("res://assets/data/" + String(cls.get("upgrades", ""))).get("upgrades", []):
		if String(u.get("id", "")) == _card:
			_card_def = u
	if _card_def.is_empty():   # a card of another class (an old card_target, a shot's --card): open this class's first
		for u: Dictionary in GameData.load_json("res://assets/data/" + String(cls.get("upgrades", ""))).get("upgrades", []):
			if String(u.get("kind", "")) == "skill" and not _trees.tree(String(u["id"])).is_empty():
				_card = String(u["id"])
				_card_def = u
				_view = ""
				break
	if _card_def.is_empty():
		get_tree().change_scene_to_file.call_deferred(DECK_SCENE)
		return
	if _view == "" or not _trees.tree(_card)["nodes"].any(func(n: Dictionary) -> bool: return n["id"] == _view):
		_view = String(_trees.tree(_card)["nodes"][0]["id"])
	_build()


## True when this screen lays itself out over the whole phone width.
func full_width() -> bool:
	return UiMode.mobile()


func _draw() -> void:
	if full_width():
		return
	Journal.draw_desk(self, get_viewport_rect().size)
	Journal.draw_book(self, Journal.BOOK)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(DECK_SCENE)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_R:
		_reset()


func _save() -> void:
	if not Prefs.current().is_fixed():
		Prefs.current().slot_store().save(_slot)


func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_build()


var _cards_list: Array = []   # the class's skill cards with a tree: [{id, name}]


func _build() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	var root := Control.new()
	root.size = get_viewport_rect().size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	if UiMode.mobile():
		_build_mobile(root)
		return
	Journal.back_tab(root, func() -> void: get_tree().change_scene_to_file(DECK_SCENE))   # "Trở lại" (web .back-tab)
	var hint := Journal.ink("↑ ↓ chọn thẻ · ← → chọn nút · Enter nâng · Esc về Bộ thẻ", 15, Journal.PAPER)
	hint.position = Vector2(Journal.BOOK.position.x, Journal.BOOK.end.y + 14)
	root.add_child(hint)
	if _cards_list.is_empty():
		var cls: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
		for u: Dictionary in GameData.load_json("res://assets/data/" + String(cls.get("upgrades", ""))).get("upgrades", []):
			if not _trees.tree(String(u.get("id", ""))).is_empty():
				_cards_list.append({"id": String(u["id"]), "name": String(u.get("name", u["id"]))})
	# left page (web screen-cardtree-journal): the title, its line, one row per card with a tree
	var left := VBoxContainer.new()
	left.position = Vector2(110, 66)
	left.custom_minimum_size = Vector2(470, 0)
	left.add_theme_constant_override("separation", 0)
	root.add_child(left)
	left.add_child(Journal.ink("Cây thẻ", 44))
	left.add_child(Journal.ink("Nâng từng thẻ chiêu bằng Mảnh thẻ", 20, Journal.INK_RED))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	left.add_child(gap)
	# the rows scroll (user 2026-11-30: with the new skills a class has 12 trees and the list ran off the page)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(486, LIST_H)
	left.add_child(sc)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	sc.add_child(rows)
	for c: Dictionary in _cards_list:
		var row := _card_row(c)
		rows.add_child(row)
		if String(c["id"]) == _card:
			sc.ensure_control_visible.call_deferred(row)
	# right page: the card, points and shards, its nodes as named boxes joined by ink, the node's text and cost
	var t := _trees.tree(_card)
	var v := VBoxContainer.new()
	v.position = RIGHT_PAGE.position + Vector2(0, -8)
	v.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	v.add_theme_constant_override("separation", 2)
	root.add_child(v)
	var h2 := Journal.ink(String(_card_def.get("name", _card)), 32)
	var under := StyleBoxFlat.new()
	under.bg_color = Color(0, 0, 0, 0)
	under.border_color = Journal.INK
	under.border_width_bottom = 3
	h2.add_theme_stylebox_override("normal", under)
	v.add_child(h2)
	v.add_child(Journal.ink("Điểm đã dùng %d/%d · Mảnh thẻ %d" % [_trees.points(_slot, _card), int(t.get("max_points", 0)), _slot.shards], 20, Journal.INK_RED))
	var area := Control.new()
	area.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 318)   # rows 0..3 (86 px each) + the reset line above the seal
	v.add_child(area)
	var nodes: Array = t.get("nodes", [])
	var at := func(n: Dictionary) -> Vector2: return Vector2(10 + int(n.get("col", 0)) * 160, 4 + int(n.get("row", 0)) * 86)
	area.draw.connect(func() -> void:
		for n: Dictionary in nodes:
			for q: String in n.get("requires", []):
				var p: Vector2 = at.call(_trees.node(_card, q))
				var c: Vector2 = at.call(n)
				area.draw_line(p + Vector2(60, 58), c + Vector2(60, 0), Journal.INK, 3.0))
	for n: Dictionary in nodes:
		var b := _node_box(n)
		b.position = at.call(n)
		area.add_child(b)
	var n := _trees.node(_card, _view)
	var r := _trees.rank(_slot, _card, _view)
	var d := Journal.ink(String(n.get("desc", "")), 22)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	v.add_child(d)
	var mx := int(n.get("max_rank", 1))
	# cost with owned → after on one line, like the skill tree (user 2026-11-29: show what a level spends); a second
	# ledger row pushed the reset link under the seal
	var price := _trees.cost(_slot, _card)
	var have := int(_slot.shards)
	var cost_txt := ("%d Mảnh · có %d → %s" % [price, have, str(have - price) if have >= price else "thiếu %d" % (price - have)]) if r < mx else "Đã tối đa"
	v.add_child(Journal.ledger("", "Giá cấp kế", cost_txt, 20, Journal.INK_RED if r < mx and have < price else Journal.INK))
	var refund := _trees.spent(_slot, _card)   # web proposal approved 2026-11-26: Đặt lại thẻ (R), pressed twice
	var rs := Journal.link(("Chắc chắn đặt lại? Bấm lần nữa (R)" if _reset_armed else "Đặt lại thẻ ▸ (R) · hoàn %d Mảnh thẻ" % refund), 18)
	rs.disabled = refund <= 0
	rs.pressed.connect(_reset)
	# on the left page under the card list: on the right a two-line node text pushed it under the seal (2026-11-30)
	var air := Control.new()
	air.custom_minimum_size = Vector2(0, 10)
	left.add_child(air)
	rs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(rs)
	var why := _trees.why_not(_slot, _card, _view)
	var up := Journal.seal("Nâng ▶", Vector2(200, 60), 26)
	up.position = RIGHT_PAGE.end - Vector2(200, 60)
	up.focus_mode = Control.FOCUS_NONE
	up.disabled = why != ""
	up.tooltip_text = why
	up.pressed.connect(_learn)
	root.add_child(up)


func _reset() -> void:
	if _trees.spent(_slot, _card) <= 0:
		return
	var back := _trees.spent(_slot, _card)
	Notice.ask("reset_cards", "Đặt lại thẻ?", "Bỏ hết các nút đã nâng của thẻ này, hoàn lại Mảnh thẻ.",
		"Nhận lại: %d Mảnh thẻ" % back, "Đặt lại", func() -> void:
			_trees.reset(_slot, _card)
			_save()
			Notice.note("Đã đặt lại thẻ", "Hoàn %d Mảnh thẻ" % back, UiIcons.texture("nav_deck"))
			_rebuild())


func _learn() -> void:
	if _trees.buy(_slot, _card, _view):
		Sfx.play("buy")
		_save()
		Notice.note("Đã nâng thẻ", "Còn %d Mảnh thẻ" % _slot.shards, UiIcons.texture("nav_deck"))
		_rebuild()
	elif _trees.why_not(_slot, _card, _view) != "":   # a phone's faded "Nâng" still takes the touch: say why
		Notice.note("Chưa nâng được", _trees.why_not(_slot, _card, _view), UiIcons.texture("nav_deck"), true)


## A card row on the left page: its icon and name; the open card is ink. Focus / a click opens its tree.
const LIST_H := 436.0   # the card rows' scroll height, title to the page's lower edge


func _card_row(c: Dictionary) -> Button:
	var on := String(c["id"]) == _card
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(470, 44)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Journal.INK if on else Color(0, 0, 0, 0)
	flat.border_color = Journal.DOTS
	flat.border_width_bottom = 2
	b.add_theme_stylebox_override("normal", flat)
	var lit := flat.duplicate() as StyleBoxFlat
	lit.bg_color = Journal.INK
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, lit)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var ic := UiKit.card_icon(String(c["id"]), 36.0)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var l := Journal.ink(String(c["name"]), 24, Journal.PAPER if on else Journal.INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	b.focus_entered.connect(func() -> void:
		l.add_theme_color_override("font_color", Journal.PAPER)
		_open_card(String(c["id"])))
	b.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", Journal.PAPER if String(c["id"]) == _card else Journal.INK))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	if on:
		b.call_deferred("grab_focus")
	return b


func _open_card(id: String) -> void:
	if id == _card:
		return
	_card = id
	Prefs.current().card_target = id
	for c: Dictionary in _cards_list:
		if String(c["id"]) == id:
			_card_def = {"id": id, "name": c["name"]}
	_view = String(_trees.tree(_card)["nodes"][0]["id"])
	_rebuild()


## A node as a named sketch box (web .cn): learned rose, the viewed one ink; "rank/max" under the name.
func _node_box(n: Dictionary) -> Button:
	var id := String(n["id"])
	var r := _trees.rank(_slot, _card, id)
	var on := id == _view
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE   # ← → move between nodes (the rows own the focus)
	b.custom_minimum_size = Vector2(120, 58)
	b.size = b.custom_minimum_size
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Journal.INK if on else (Color("c88a7a") if r > 0 else Journal.SKETCH)
		sb.border_color = Journal.GOLD if on else Journal.INK
		sb.set_border_width_all(4 if on else 3)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	for t in [[String(n.get("name", id)), 17], ["%d/%d" % [r, int(n.get("max_rank", 1))], 14]]:
		var sz: int = t[1]
		while sz > 12 and ThemeDB.fallback_font.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 108.0:
			sz -= 1   # a long name shrinks to fit the 120 px box ("Ánh sáng mạnh" ran out of it, 2026-11-30)
		var l := Journal.ink(t[0], sz, Journal.PAPER if on else Journal.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	b.pressed.connect(func() -> void:
		if on:
			_learn()
		else:
			_view = id
			_rebuild())
	return b


## ← → walk the open card's nodes in order; Enter learns the viewed one.
func _input(event: InputEvent) -> void:
	var nodes: Array = _trees.tree(_card).get("nodes", []) if _trees != null else []
	if nodes.is_empty():
		return
	var ids := nodes.map(func(n: Dictionary) -> String: return String(n["id"]))
	var i := ids.find(_view)
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		_view = ids[posmod(i + (1 if event.is_action_pressed("ui_right") else -1), ids.size())]
		get_viewport().set_input_as_handled()
		_rebuild()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_learn()


## The phone card tree ("Thanh đáy", user 2026-12-05 "hoàn thiện tất cả"): the cards with a tree as big rows on the
## left, the open card's nodes as big boxes in the middle (tap: view, again: upgrade), the node's text, price,
## Đặt lại and a big "Nâng" on the right.
func _build_mobile(root: Control) -> void:
	var vp := get_viewport_rect().size
	var m := MobileKit.MARGIN
	if _cards_list.is_empty():
		var cls: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
		for u: Dictionary in GameData.load_json("res://assets/data/" + String(cls.get("upgrades", ""))).get("upgrades", []):
			if not _trees.tree(String(u.get("id", ""))).is_empty():
				_cards_list.append({"id": String(u["id"]), "name": String(u.get("name", u["id"]))})
	MobileKit.background(root, vp)
	MobileKit.top_bar(root, vp.x, "Cây thẻ", func() -> void: get_tree().change_scene_to_file(DECK_SCENE),
		[["shard", str(_slot.shards), "Mảnh thẻ"]], func() -> void: MobileKit.settings(root))
	var top := MobileKit.TOP_H + 24.0
	var h := vp.y - top - 24.0
	var lw := 380.0
	var rw := 460.0
	var mw := vp.x - 2 * m - lw - rw - 48
	var left := MobileKit.panel(root, Rect2(m, top, lw, h))
	var list := MobileKit.scroll_list(left, Rect2(16, 16, lw - 32, h - 32), 8)
	for c: Dictionary in _cards_list:
		var id := String(c["id"])
		var on := id == _card
		var b := MobileKit.button(Rect2(), MobileKit.box(MobileKit.PANEL_IN if on else MobileKit.NODE, MobileKit.GOLD if on else MobileKit.CHIP_RIM, 3),
			MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 3), func() -> void: _open_card(id))
		b.custom_minimum_size = Vector2(lw - 54, 88)
		var ic := UiKit.card_icon(id, 56.0)
		ic.position = Vector2(14, 16)
		ic.size = Vector2(56, 56)
		b.add_child(ic)
		var l := MobileKit.label(String(c["name"]), 28, MobileKit.GOLD if on else MobileKit.TEXT)
		l.position = Vector2(84, 0)
		l.size = Vector2(lw - 54 - 84 - 6, 88)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		b.add_child(l)
		list.add_child(b)
	# the open card's nodes
	var t := _trees.tree(_card)
	var mid := MobileKit.panel(root, Rect2(m + lw + 24, top, mw, h))
	var title := MobileKit.label(String(_card_def.get("name", _card)), 36, MobileKit.GOLD)
	title.position = Vector2(24, 12)
	mid.add_child(title)
	var pts := MobileKit.label("Điểm %d/%d" % [_trees.points(_slot, _card), int(t.get("max_points", 0))], 28, MobileKit.ORANGE)
	pts.position = Vector2(24, 58)
	mid.add_child(pts)
	var nodes: Array = t.get("nodes", [])
	var cols := 1
	var rows := 1
	for n: Dictionary in nodes:
		cols = maxi(cols, int(n.get("col", 0)) + 1)
		rows = maxi(rows, int(n.get("row", 0)) + 1)
	var bw := minf(200.0, (mw - 48 - (cols - 1) * 20) / cols)
	var bh := minf(96.0, (h - 110 - 20 - (rows - 1) * 24) / rows)
	var at := func(n: Dictionary) -> Vector2:
		return Vector2(24 + int(n.get("col", 0)) * (bw + 20), 110 + int(n.get("row", 0)) * (bh + 24))
	var lines := Control.new()
	lines.size = mid.size
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(lines)
	lines.draw.connect(func() -> void:
		for n: Dictionary in nodes:
			for q: String in n.get("requires", []):
				var p: Vector2 = at.call(_trees.node(_card, q))
				var c: Vector2 = at.call(n)
				lines.draw_line(p + Vector2(bw * 0.5, bh), c + Vector2(bw * 0.5, 0), MobileKit.RIM, 4.0))
	for n: Dictionary in nodes:
		var id := String(n["id"])
		var r := _trees.rank(_slot, _card, id)
		var on := id == _view
		var b := MobileKit.button(Rect2(at.call(n), Vector2(bw, bh)),
			MobileKit.box(MobileKit.PANEL_IN if on else (Color("5a2a3a") if r > 0 else MobileKit.NODE), MobileKit.GOLD if on else (MobileKit.RIM if r > 0 else MobileKit.CHIP_RIM), 5 if on else 3),
			MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 5), func() -> void:
				if _view == id:
					_learn()
				else:
					_view = id
					_rebuild())
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nm := MobileKit.label(String(n.get("name", id)), 26, MobileKit.GOLD if on or r > 0 else MobileKit.TEXT)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		col.add_child(nm)
		var rk := MobileKit.label("%d/%d" % [r, int(n.get("max_rank", 1))], 26, MobileKit.SOFT)
		rk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(rk)
		b.add_child(col)
		mid.add_child(b)
	# the viewed node
	var right := MobileKit.panel(root, Rect2(vp.x - m - rw, top, rw, h))
	var n := _trees.node(_card, _view)
	var r := _trees.rank(_slot, _card, _view)
	var mx := int(n.get("max_rank", 1))
	var nt := MobileKit.label(String(n.get("name", _view)), 36, MobileKit.GOLD)
	nt.position = Vector2(24, 12)
	right.add_child(nt)
	var body := MobileKit.scroll_list(right, Rect2(24, 64, rw - 48, h - 64 - 24 - 104 - 12 - 72 - 12), 6)
	body.add_child(MobileKit.para(String(n.get("desc", "")), rw - 80, 28))
	var price := _trees.cost(_slot, _card)
	var have := int(_slot.shards)
	if r < mx:
		body.add_child(MobileKit.row("shard", "Giá cấp kế", str(price), MobileKit.GOLD, 28))
		body.add_child(MobileKit.row("shard", "Đang có", "%d → %s" % [have, str(have - price) if have >= price else "thiếu %d" % (price - have)],
			MobileKit.GOLD if have >= price else Color("ff7a6a"), 28))
	else:
		body.add_child(MobileKit.para("Đã tối đa.", rw - 80, 28, MobileKit.SOFT))
	var refund := _trees.spent(_slot, _card)
	var rs := MobileKit.action("Đặt lại · hoàn %d Mảnh" % refund, _reset, 72, 28)
	rs.position = Vector2(24, h - 24 - 104 - 12 - 72)
	rs.size = Vector2(rw - 48, 72)
	rs.disabled = refund <= 0
	right.add_child(rs)
	var why := _trees.why_not(_slot, _card, _view)
	var up := MobileKit.go_button(right, Rect2(24, h - 24 - 104, rw - 48, 104), "Nâng ▸", _learn, 44)
	if why != "":   # faded, but a touch says why (_learn's note; it was dead, audit 2026-12-08)
		up.modulate = Color(1, 1, 1, 0.5)
