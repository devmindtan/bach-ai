extends Node2D
## The deck screen (design/ux/deck.md, rules in design/skill-tree-v2.md §2): three deck tabs; the
## class's cards in a grid (skills, then stats), cards in the deck framed gold with a tick, the starting
## skill locked; the viewed card on the right with add / remove and, for a skill card with a tree, its
## points and the "Cây thẻ" button; the deck counts and "Bộ mặc định" below. Changes save at once.
##
## Command line (after `--`), for shots: --deck-view=<card id>, --deck-odds (the odds table open).

const LOBBY_SCENE := "res://src/lobby/lobby.tscn"
const TREE_SCENE := "res://src/front/card_tree.tscn"
const TILE := Vector2(76, 76)   # journal: sketch cells on the left page (design-web screen-deck-journal)
const LEFT_PAGE := Rect2(110, 74, 470, 572)
const RIGHT_PAGE := Rect2(660, 74, 470, 572)
const TIER_INK := {"common": Color("3a2414"), "rare": Color("3a6aaa"), "epic": Color("7a3ab8"), "legendary": Color("c0801a")}

var _slot: Slot
var _ups: Array = []
var _start: Array = []
var _cfg := {}
var _trees: CardTree
var _view := ""
var _layer: CanvasLayer


func _ready() -> void:
	Sfx.music("menu")
	var prefs := Prefs.current()
	if prefs.is_fixed():
		prefs.ensure_preview_slot()
	elif prefs.active_slot == null:
		prefs.ensure_slots()
	_slot = prefs.active_slot
	if _slot == null:
		get_tree().change_scene_to_file.call_deferred("res://src/front/characters.tscn")
		return
	var cls: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
	_ups = GameData.load_json("res://assets/data/" + String(cls.get("upgrades", ""))).get("upgrades", [])
	_start = cls.get("start_skills", {}).keys()
	_trees = CardTree.load_default()
	_cfg = _trees.data.get("deck", {"skills": 8, "stats": 6, "slots": 3})
	_ensure_decks()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--deck-view="):
			_view = a.get_slice("=", 1)
		if a.begins_with("--deck-filter="):   # shots: one rarity only
			_filter = a.get_slice("=", 1)
	if _view == "":
		_view = String(_start[0]) if not _start.is_empty() else ""
	_build()
	if "--deck-odds" in OS.get_cmdline_user_args() and not UiMode.mobile():   # shots: the card odds table open
		_show_odds.call_deferred()


## The slot always has cfg.slots decks; an empty one starts as the default deck.
func _ensure_decks() -> void:
	while _slot.decks.size() < int(_cfg.get("slots", 3)):
		_slot.decks.append({"name": "Bộ %d" % (_slot.decks.size() + 1), "cards": Deck.default_cards(_ups, _start, _cfg)})
	_slot.deck_active = clampi(_slot.deck_active, 0, _slot.decks.size() - 1)
	if Prefs.current().is_fixed():   # shots: --deck-name=Săn trùm ải 20 names the open deck
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--deck-name="):
				_slot.decks[_slot.deck_active]["name"] = a.get_slice("=", 1).left(16)


func _cards() -> Array:
	return _slot.decks[_slot.deck_active].get("cards", [])


func _set_cards(cards: Array) -> void:
	_slot.decks[_slot.deck_active]["cards"] = cards
	_save()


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
		get_tree().change_scene_to_file(LOBBY_SCENE)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_Q or k == KEY_E:
			_set_kind(1 - _kind)
		elif k == KEY_T:
			_open_tree(_view)
		elif k == KEY_R:
			_default_deck()
		elif k == KEY_O:
			_show_odds()
		elif k == KEY_N and _name_edit != null:
			_name_edit.grab_focus.call_deferred()
			_name_edit.select_all.call_deferred()
		elif k == KEY_C:
			_copy_deck()
		elif k == KEY_F:
			_next_filter()


func _save() -> void:
	if not Prefs.current().is_fixed():
		Prefs.current().slot_store().save(_slot)


func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_build()


func _card(id: String) -> Dictionary:
	for u: Dictionary in _ups:
		if String(u.get("id", "")) == id:
			return u
	return {}


var _kind := 0   # the left page's tab: 0 Chiêu, 1 Chỉ số (Q / E)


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
	Journal.back_tab(root, func() -> void: get_tree().change_scene_to_file(LOBBY_SCENE))   # "Trở lại" (web .back-tab)
	var hint := Journal.ink("←↑↓→ chọn thẻ · Q / E chiêu / chỉ số · F lọc · Enter thêm / bỏ · T cây thẻ · N đặt tên · C chép bộ · Esc về sổ", 15, Journal.PAPER)
	hint.position = Vector2(Journal.BOOK.position.x, Journal.BOOK.end.y + 14)
	root.add_child(hint)
	# the decks are bookmark ribbons (web screen-deck-journal)
	Journal.ribbons(root, _slot.decks.map(func(d: Dictionary) -> String: return String(d.get("name", "Bộ"))),
		[Color("8a3a3a"), Color("3a6a8a"), Color("6a8a3a")], _slot.deck_active, func(i: int) -> void:
		_slot.deck_active = i
		_save()
		_rebuild())
	# left page: the title, its line, the Chiêu / Chỉ số tabs, the cards
	var left := VBoxContainer.new()
	left.position = LEFT_PAGE.position + Vector2(0, -8)
	left.custom_minimum_size = Vector2(LEFT_PAGE.size.x, 0)
	left.add_theme_constant_override("separation", 6)
	root.add_child(left)
	left.add_child(Journal.ink("Bộ thẻ", 44))
	var sub := Journal.ink("Thẻ mang vào trận: lên cấp trong trận chỉ ra thẻ trong bộ", 20, Journal.INK_RED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(LEFT_PAGE.size.x, 0)
	left.add_child(sub)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	left.add_child(tabs)
	for i in 2:
		var t := Button.new()
		t.text = ["Chiêu", "Chỉ số"][i]
		t.focus_mode = Control.FOCUS_NONE
		t.add_theme_font_size_override("font_size", 18)
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Journal.INK if i == _kind else Color(0, 0, 0, 0)
			sb.border_color = Journal.INK
			sb.set_border_width_all(2)
			sb.content_margin_left = 8
			sb.content_margin_right = 8
			t.add_theme_stylebox_override(st, sb)
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			t.add_theme_color_override(k, Journal.PAPER if i == _kind else Journal.INK)
		t.pressed.connect(func() -> void: _set_kind(i))
		tabs.add_child(t)
	# user 2026-12-03 (review): filter the cards by rarity, F cycles all -> common -> ... -> legendary
	var flt := Button.new()
	flt.text = "Lọc: %s (F)" % ("Tất cả" if _filter == "" else UiKit.RARITY_NAME.get(_filter, _filter))
	flt.focus_mode = Control.FOCUS_NONE
	flt.flat = true
	flt.add_theme_font_size_override("font_size", 16)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		flt.add_theme_color_override(k, TIER_INK.get(_filter, Journal.INK) if _filter != "" else Journal.INK_SOFT)
	flt.pressed.connect(_next_filter)
	tabs.add_child(flt)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	var focus: Control = null
	for u: Dictionary in _list():
		var t := _tile(u)
		grid.add_child(t)
		if String(u["id"]) == _view:
			focus = t
	if focus == null and grid.get_child_count() > 0:
		focus = grid.get_child(0)
	if focus != null:
		focus.call_deferred("grab_focus")
	_deck_page(root)


## The cards of the tab: skills (the starting one first) or stats, the deck's kind only.
func _list() -> Array:
	var kind := "skill" if _kind == 0 else "stat"
	var out := []
	for u: Dictionary in _ups:
		if String(u.get("kind", "")) == kind and Deck.is_deck_card(u):
			out.append(u)
	# user 2026-12-03: by rarity (the starting skill first, then common -> legendary), the data order within a rarity
	var order := {"common": 1, "rare": 2, "epic": 3, "legendary": 4}
	var keyed := []
	for k in out.size():
		var u: Dictionary = out[k]
		var rank := 0 if _start.has(String(u["id"])) else int(order.get(String(u.get("rarity", "common")), 5))
		keyed.append([rank, k, u])
	keyed.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	var sorted: Array = keyed.map(func(e: Array) -> Dictionary: return e[2])
	if _filter != "":
		sorted = sorted.filter(func(u: Dictionary) -> bool: return String(u.get("rarity", "common")) == _filter)
	return sorted


const FILTERS := ["", "common", "rare", "epic", "legendary"]
var _filter := ""   # "" = every rarity


func _next_filter() -> void:
	_filter = FILTERS[(FILTERS.find(_filter) + 1) % FILTERS.size()]
	var l := _list()
	if not l.is_empty() and not l.any(func(u: Dictionary) -> bool: return String(u["id"]) == _view):
		_view = String(l[0]["id"])
	_rebuild()


func _set_kind(i: int) -> void:
	if i != _kind:
		_kind = i
		_view = String(_list()[0]["id"]) if not _list().is_empty() else ""
		_rebuild()


## A card: its icon in a sketch cell framed in its tier's ink; in the deck: a green tick; viewed: ink + gold.
## Focus views it; Enter / a click adds or removes it.
func _tile(u: Dictionary) -> Button:
	var id := String(u["id"])
	var in_deck := _cards().has(id) or _start.has(id)
	var on := id == _view
	var b := Button.new()
	b.custom_minimum_size = TILE
	b.focus_mode = Control.FOCUS_ALL
	var tier := String(u.get("rarity", "common"))
	_sketch(b, TIER_INK.get(tier, Journal.INK), on, false)
	var ic := UiKit.card_icon(id, 52.0)
	ic.position = (TILE - Vector2(52, 52)) * 0.5
	ic.size = Vector2(52, 52)
	if String(u.get("kind", "")) == "stat":   # pale line art in ink on paper
		ic.modulate = Journal.PAPER if on else Journal.INK
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	if not _start.has(id):   # user 2026-12-03: the card's points in the top-left corner, to count the deck at a glance
		var badge := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = TIER_INK.get(tier, Journal.INK)
		sb.set_corner_radius_all(9)
		sb.content_margin_left = 5
		sb.content_margin_right = 5
		badge.add_theme_stylebox_override("panel", sb)
		var n := Journal.ink(str(Deck.cost(u, _cfg)), 14, Journal.PAPER)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_child(n)
		badge.position = Vector2(-6, -6)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
	if in_deck:
		var tick := Journal.ink("✓", 26, Color("2a7a3a"))
		tick.position = Vector2(TILE.x - 20, -10)
		b.add_child(tick)
	Tip.attach(b, String(u.get("name", id)), String(u.get("desc", "")), TIER_INK.get(tier, Journal.INK), id,
		"%s · %d điểm hiếm" % [UiKit.RARITY_NAME.get(tier, tier), Deck.cost(u, _cfg)])
	b.focus_entered.connect(func() -> void:
		if _view != id:
			_view = id
			_rebuild())
	b.pressed.connect(func() -> void:
		if _start.has(id):   # the starting skill is always in the deck
			return
		var has := _cards().has(id)
		var why := Deck.why_not_remove(_cards(), id, _start) if has else Deck.why_not_add(_cards(), _ups, id, _cfg)
		if why == "":
			_set_cards(Deck.remove(_cards(), id, _start) if has else _cards() + [id])
			_rebuild()
		else:
			_why = why
			_rebuild())
	return b


var _why := ""   # why the last add / remove did not happen (shown once under the card)


## The right page "Bộ đang dùng": the skill and stat slots, the rarity points and bar, the viewed card, the card
## tree line (T) and the seal "Dùng bộ này".
func _deck_page(root: Control) -> void:
	_note = null
	var v := VBoxContainer.new()
	v.position = RIGHT_PAGE.position + Vector2(0, -8)
	v.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	v.add_theme_constant_override("separation", 4)
	root.add_child(v)
	# the deck's own name, typed (design-web deck-name B, chosen 2026-11-30): N or a click edits, Enter keeps it
	var under := StyleBoxFlat.new()
	under.bg_color = Color(0, 0, 0, 0)
	under.border_color = Journal.INK
	under.border_width_bottom = 3
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(Journal.ink("Tên:", 28, Journal.INK_SOFT))
	_name_edit = LineEdit.new()
	_name_edit.text = String(_slot.decks[_slot.deck_active].get("name", ""))
	_name_edit.max_length = NAME_MAX
	_name_edit.placeholder_text = "Bộ %d" % (_slot.deck_active + 1)
	_name_edit.add_theme_font_size_override("font_size", 28)
	_name_edit.add_theme_color_override("font_color", Journal.INK)
	_name_edit.add_theme_color_override("font_placeholder_color", Journal.DOTS)
	_name_edit.add_theme_color_override("caret_color", Journal.INK)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "focus", "read_only"]:
		_name_edit.add_theme_stylebox_override(st, under)
	_name_edit.text_submitted.connect(func(_t: String) -> void: _keep_name())
	_name_edit.focus_exited.connect(_keep_name)
	head.add_child(_name_edit)
	v.add_child(Journal.ink("N đặt tên (tối đa %d chữ) · Enter lưu" % NAME_MAX, 15, Journal.INK_SOFT))
	for kind in ["skill", "stat"]:
		var ids := []
		for u: Dictionary in _ups:
			var id := String(u["id"])
			if String(u.get("kind", "")) == kind and (_cards().has(id) or _start.has(id)) and not ids.has(id):
				ids.append(id)
		var n := int(_cfg.get("skills" if kind == "skill" else "stats", 8 if kind == "skill" else 6))
		v.add_child(Journal.ink("%s %d/%d" % ["Chiêu" if kind == "skill" else "Chỉ số", ids.size(), n], 20, Journal.INK_SOFT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		for k in n:
			var cell := Control.new()   # a dashed slot, the card's icon when filled
			cell.custom_minimum_size = Vector2(54, 54)
			cell.draw.connect(func() -> void:
				var r := Rect2(Vector2.ZERO, cell.custom_minimum_size)
				var x := 0.0
				while x < r.size.x:
					cell.draw_rect(Rect2(x, 0, 5, 2), Journal.INK)
					cell.draw_rect(Rect2(x, r.size.y - 2, 5, 2), Journal.INK)
					cell.draw_rect(Rect2(0, x, 2, 5), Journal.INK)
					cell.draw_rect(Rect2(r.size.x - 2, x, 2, 5), Journal.INK)
					x += 9.0)
			if k < ids.size():
				var ic := UiKit.card_icon(String(ids[k]), 44.0)
				ic.position = Vector2(5, 5)
				ic.size = Vector2(44, 44)
				if kind == "stat":
					ic.modulate = Journal.INK
				cell.add_child(ic)
			row.add_child(cell)
	var used := Deck.points(_cards(), _ups, _cfg)
	var budget := int(_cfg.get("budget", 0))
	v.add_child(Journal.ledger("", "Điểm hiếm", "%d/%d" % [used, budget], 20))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(300, 18)
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(0, 0, 300, 16), Journal.INK, false, 3.0)
		bar.draw_rect(Rect2(2, 2, 296.0 * clampf(float(used) / maxf(1.0, budget), 0.0, 1.0), 12), Journal.INK_RED))
	v.add_child(bar)
	var u := _card(_view)
	if not u.is_empty():
		_note = Journal.note(String(u.get("name", _view)), String(u.get("desc", "")), 18)
		v.add_child(_note)
		if _why != "":
			var w := Journal.ink(_why, 17, Journal.INK_RED)
			w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
			v.add_child(w)
			_why = ""
		if not _trees.tree(_view).is_empty():
			var card := _view
			var link := Button.new()
			link.text = "Cây thẻ ▸ nâng thẻ bằng Mảnh thẻ (phím T)"
			link.flat = true
			link.focus_mode = Control.FOCUS_NONE
			link.alignment = HORIZONTAL_ALIGNMENT_LEFT
			link.add_theme_font_size_override("font_size", 18)
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				link.add_theme_color_override(k, Journal.INK if k == "font_color" else Journal.INK_RED)
			link.pressed.connect(func() -> void: _open_tree(card))
			v.add_child(link)
	# web proposal approved 2026-11-26: Bộ mặc định (R), Tỉ lệ thẻ (O). A flow row: a long deck name (16 letters) in
	# "Chép sang …" wraps to a second line instead of running past the page (V6 pixel font, 2026-12-04).
	var links := HFlowContainer.new()
	links.add_theme_constant_override("h_separation", 18)
	links.add_theme_constant_override("v_separation", 4)
	v.add_child(links)
	var dflt := Journal.link("Bộ mặc định (R)", 18)
	dflt.pressed.connect(_default_deck)
	links.add_child(dflt)
	var odds := Journal.link("Tỉ lệ thẻ (O)", 18)
	odds.pressed.connect(_show_odds)
	links.add_child(odds)
	var copy := Journal.link("Chép sang %s (C)" % _deck_name(_next_deck()), 18)
	copy.pressed.connect(_copy_deck)
	links.add_child(copy)
	var use := Journal.seal("Dùng bộ này ▶", Vector2(260, 62), 26)
	use.position = RIGHT_PAGE.end - Vector2(260, 62)
	use.focus_mode = Control.FOCUS_NONE   # the cards own the arrows; Enter on the seal is the mouse's
	_page = v
	_seal = use
	_fit_note.call_deferred()
	use.pressed.connect(func() -> void:
		_save()   # the open deck is the one the runs use (deck_active); back to the journal
		get_tree().change_scene_to_file(LOBBY_SCENE))
	root.add_child(use)


const NAME_MAX := 16
var _name_edit: LineEdit


var _note: RichTextLabel   # the viewed card's text on the right page
var _page: Control         # the right page's column
var _seal: Control         # "Dùng bộ này"


## User 2026-12-03: a long card text pushed the links into the "Dùng bộ này" seal. The text shrinks a size at a
## time (18 down to 13) until the column ends above the seal.
func _fit_note() -> void:
	if _note == null or not is_instance_valid(_note) or _page == null or not is_instance_valid(_page):
		return
	var u := _card(_view)
	for sz in [17, 16, 15, 14, 13]:
		if not overlaps_seal():
			return
		var tmp := Journal.note(String(u.get("name", _view)), String(u.get("desc", "")), sz)
		_note.text = tmp.text
		tmp.free()
		_note.add_theme_font_size_override("normal_font_size", sz)
		await get_tree().process_frame


## True when the right page's column reaches the seal (tests read it too).
func overlaps_seal() -> bool:
	if _page == null or _seal == null or not is_instance_valid(_page):
		return false
	return _page.position.y + _page.get_combined_minimum_size().y > _seal.position.y - 14.0


func _deck_name(i: int) -> String:
	var n := String(_slot.decks[i].get("name", "")).strip_edges()
	return n if n != "" else "Bộ %d" % (i + 1)


func _next_deck() -> int:
	return (_slot.deck_active + 1) % _slot.decks.size()


## Keeps the typed name (an empty one falls back to "Bộ N"), saves, and redraws the ribbons.
func _keep_name() -> void:
	if _name_edit == null or not is_instance_valid(_name_edit):
		return
	var n := _name_edit.text.strip_edges().left(NAME_MAX)
	if n == String(_slot.decks[_slot.deck_active].get("name", "")):
		return
	_slot.decks[_slot.deck_active]["name"] = n if n != "" else "Bộ %d" % (_slot.deck_active + 1)
	_save()
	_rebuild.call_deferred()


## "Chép sang …" (Neverwinter-like): the open deck's cards go to the next deck, which opens.
func _copy_deck() -> void:
	var to := _next_deck()
	_slot.decks[to]["cards"] = _cards().duplicate()
	_slot.deck_active = to
	_save()
	Notice.note("Đã chép bộ thẻ", "sang " + _deck_name(to))
	_rebuild()


func _default_deck() -> void:
	_set_cards(Deck.default_cards(_ups, _start, _cfg))
	_rebuild()


func _open_tree(card: String) -> void:
	if _trees.tree(card).is_empty():
		return
	Prefs.current().card_target = card
	get_tree().change_scene_to_file(TREE_SCENE)


## The level-up card odds table (user 2026-11-21): how the chance of rare-or-better cards grows with the run level.
func _show_odds() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(dim)
	var p := UiKit.panel(UiKit.PANEL, 22)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("Tỉ lệ thẻ khi lên cấp", 24, UiKit.GOLD))
	v.add_child(UiKit.label("Cấp trong trận càng cao càng dễ ra thẻ hiếm trở lên. Rương báu và rương vàng có tỉ lệ riêng.", 14, UiKit.MUTED))
	v.add_child(UiKit.rarity_odds_table(CardRarity.load_default(), [1, 5, 10, 15, 20, 25, 30]))
	v.add_child(UiKit.label("Thẻ chỉ số không giới hạn cấp: hết thẻ chiêu để nâng thì vẫn luôn có thẻ chỉ số.", 14, UiKit.TEXT))
	var close := UiKit.button("Đóng", func() -> void:
		dim.queue_free()
		p.queue_free(), Vector2(0, 40), 16)
	v.add_child(close)
	Journal.restyle(p)
	var paper := StyleBoxFlat.new()   # a loose sheet of the journal
	paper.bg_color = Journal.PAPER
	paper.border_color = Journal.EDGE
	paper.set_border_width_all(4)
	paper.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", paper)
	_layer.add_child(p)
	var vs := get_viewport_rect().size
	p.position = (Vector2(minf(vs.x, 1280.0), vs.y) - p.get_combined_minimum_size()) / 2.0   # the 1280 frame (phones widen it)
	close.call_deferred("grab_focus")


## A sketch cell: paper (rose once [param filled]) with a [param frame] ink border; viewed/focused: ink, gold frame.
func _sketch(b: Button, frame: Color, on: bool, filled: bool) -> void:
	for st in ["normal", "hover", "focus", "pressed"]:
		var lit: bool = on or st != "normal"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Journal.INK if on else (Color("d8a898") if filled else Journal.SKETCH)
		sb.border_color = Journal.GOLD if lit else frame
		sb.set_border_width_all(4 if lit else 3)
		b.add_theme_stylebox_override(st, sb)
	b.mouse_entered.connect(func() -> void: b.grab_focus())


## Mảnh thẻ in the wallet: the 12 px glyph drawn x2 (UiKit.stat would draw it at x1, too small).
func _shard_stat(text: String, tip: String, font := 16) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	Tip.attach(row, tip)
	row.add_child(UiKit.icon("shard", 24.0))
	var l := UiKit.label(text, font, UiKit.TEXT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


## The phone deck screen ("Thanh đáy", user 2026-12-05 "hoàn thiện tất cả"): deck chips, Chiêu / Chỉ số and the rarity
## filter over big card cells (tap: view, tap again: add / remove); the deck's slots, points, the viewed card, Cây thẻ,
## Bộ mặc định, Chép sang and a big "Dùng bộ này" on the right.
func _build_mobile(root: Control) -> void:
	_note = null
	var vp := get_viewport_rect().size
	var m := MobileKit.MARGIN
	MobileKit.background(root, vp)
	MobileKit.top_bar(root, vp.x, "Bộ thẻ", func() -> void: get_tree().change_scene_to_file(LOBBY_SCENE),
		[["shard", str(_slot.shards), "Mảnh thẻ"]], func() -> void: MobileKit.settings(root))
	var top := MobileKit.TOP_H + 20.0
	var decks := HBoxContainer.new()
	decks.position = Vector2(m, top)
	decks.add_theme_constant_override("separation", 10)
	root.add_child(decks)
	for i in _slot.decks.size():
		var c := MobileKit.chip(_deck_name(i), i == _slot.deck_active, func() -> void:
			_slot.deck_active = i
			_save()
			_rebuild(), 72, 28)
		c.custom_minimum_size.x = 130
		decks.add_child(c)
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 10)
	for i in 2:
		var c := MobileKit.chip(["Chiêu", "Chỉ số"][i], i == _kind, func() -> void: _set_kind(i), 72, 28)
		c.custom_minimum_size.x = 120
		kinds.add_child(c)
	var flt := MobileKit.chip("Lọc: %s" % ("Tất cả" if _filter == "" else UiKit.RARITY_NAME.get(_filter, _filter)), false, _next_filter, 72, 28)
	flt.custom_minimum_size.x = 260
	kinds.add_child(flt)
	var rw := 560.0
	var lw := vp.x - 2 * m - 24 - rw
	var y := top + 72 + 16
	var h := vp.y - y - 24
	var left := MobileKit.panel(root, Rect2(m, y, lw, h))
	kinds.position = Vector2(20, 16)
	left.add_child(kinds)
	var sc := ScrollContainer.new()
	sc.position = Vector2(20, 104)
	sc.size = Vector2(lw - 40, h - 124)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	left.add_child(sc)
	var grid := GridContainer.new()
	var cs := 104.0
	grid.columns = maxi(1, int((lw - 40 - 22 + 14) / (cs + 14)))
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	sc.add_child(grid)
	for u: Dictionary in _list():
		var id := String(u["id"])
		var tier := String(u.get("rarity", "common"))
		var in_deck := _cards().has(id) or _start.has(id)
		var c := MobileKit.button(Rect2(), MobileKit.box(Color("2a3a2a") if in_deck else MobileKit.NODE,
			MobileKit.GOLD if id == _view else UiKit.RARITY.get(tier, MobileKit.CHIP_RIM), 6 if id == _view else 4),
			MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 6), func() -> void:
				if _view != id:
					_view = id
					_rebuild()
					return
				if _start.has(id):
					return
				var has := _cards().has(id)
				var why := Deck.why_not_remove(_cards(), id, _start) if has else Deck.why_not_add(_cards(), _ups, id, _cfg)
				if why == "":
					_set_cards(Deck.remove(_cards(), id, _start) if has else _cards() + [id])
				else:
					_why = why
				_rebuild())
		c.custom_minimum_size = Vector2(cs, cs)
		var ic := UiKit.card_icon(id, 68.0)
		ic.position = Vector2(18, 18)
		ic.size = Vector2(68, 68)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(ic)
		if not _start.has(id):
			var pt := MobileKit.label(str(Deck.cost(u, _cfg)), 26, UiKit.RARITY.get(tier, MobileKit.TEXT))
			pt.position = Vector2(8, 2)
			c.add_child(pt)
		if in_deck:
			var tick := MobileKit.label("✓", 30, Color("8ad890"))
			tick.position = Vector2(cs - 30, 0)
			c.add_child(tick)
		grid.add_child(c)
	# the deck
	var right := MobileKit.panel(root, Rect2(vp.x - m - rw, top, rw, vp.y - top - 24))
	var rh := right.size.y
	_name_edit = LineEdit.new()
	_name_edit.text = String(_slot.decks[_slot.deck_active].get("name", ""))
	_name_edit.max_length = NAME_MAX
	_name_edit.placeholder_text = "Bộ %d" % (_slot.deck_active + 1)
	_name_edit.add_theme_font_size_override("font_size", 34)
	_name_edit.add_theme_color_override("font_color", MobileKit.GOLD)
	for st in ["normal", "focus", "read_only"]:
		var sb := MobileKit.box(MobileKit.NODE, MobileKit.CHIP_RIM if st != "focus" else MobileKit.GOLD, 3)
		sb.content_margin_left = 12
		_name_edit.add_theme_stylebox_override(st, sb)
	_name_edit.position = Vector2(24, 20)
	_name_edit.size = Vector2(rw - 48, 64)
	_name_edit.text_submitted.connect(func(_t: String) -> void: _keep_name())
	_name_edit.focus_exited.connect(_keep_name)
	right.add_child(_name_edit)
	var body := MobileKit.scroll_list(right, Rect2(24, 96, rw - 48, rh - 96 - 24 - 104 - 12 - 72 - 12), 6)
	# the viewed card and the points first, in view without scrolling (design-web mobile-gaps deck); the slots below
	var u := _card(_view)
	if not u.is_empty():
		body.add_child(MobileKit.label(String(u.get("name", _view)), 32, MobileKit.ORANGE))
		body.add_child(MobileKit.para(String(u.get("desc", "")), rw - 80, 26))
		if _why != "":
			body.add_child(MobileKit.para(_why, rw - 80, 26, Color("ff7a6a")))
			_why = ""
	var used := Deck.points(_cards(), _ups, _cfg)
	var budget := int(_cfg.get("budget", 0))
	body.add_child(MobileKit.row("", "Điểm hiếm", "%d/%d" % [used, budget], MobileKit.GOLD if used <= budget else Color("ff7a6a"), 28))
	body.add_child(points_bar(used, budget, rw - 80))   # the PC's red points bar
	for kind in ["skill", "stat"]:
		var ids := []
		for uu: Dictionary in _ups:
			var id := String(uu["id"])
			if String(uu.get("kind", "")) == kind and (_cards().has(id) or _start.has(id)) and not ids.has(id):
				ids.append(id)
		var n := int(_cfg.get("skills" if kind == "skill" else "stats", 8 if kind == "skill" else 6))
		body.add_child(MobileKit.label("%s %d/%d" % ["Chiêu" if kind == "skill" else "Chỉ số", ids.size(), n], 28, MobileKit.SOFT))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
		body.add_child(row)
		for k in n:
			var cell := Panel.new()
			cell.custom_minimum_size = Vector2(52, 52)
			cell.add_theme_stylebox_override("panel", MobileKit.box(MobileKit.NODE, MobileKit.CHIP_RIM, 2))
			if k < ids.size():
				var ic := UiKit.card_icon(String(ids[k]), 40.0)
				ic.position = Vector2(6, 6)
				ic.size = Vector2(40, 40)
				cell.add_child(ic)
			row.add_child(cell)
	var acts := HBoxContainer.new()
	acts.position = Vector2(24, rh - 24 - 104 - 12 - 72)
	acts.size = Vector2(rw - 48, 72)
	acts.add_theme_constant_override("separation", 10)
	right.add_child(acts)
	var card := _view
	for a in [["Cây thẻ", func() -> void: _open_tree(card), not _trees.tree(card).is_empty()],
			["Mặc định", _default_deck, true], ["Chép bộ", _copy_deck, true], ["Tỉ lệ", func() -> void: _m_odds(root), true]]:
		var b := MobileKit.action(String(a[0]), a[1], 72, 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not bool(a[2])
		acts.add_child(b)
	MobileKit.go_button(right, Rect2(24, rh - 24 - 104, rw - 48, 104), "Dùng bộ này ▸", func() -> void:
		_save()
		get_tree().change_scene_to_file(LOBBY_SCENE), 44)
	if "--deck-odds" in OS.get_cmdline_user_args():   # shots: the phone odds page
		_m_odds.call_deferred(root)


## The points bar under "Điểm hiếm": gold fill for [param used] of [param budget], red once over.
static func points_bar(used: int, budget: int, w: float) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(w, 14)
	var f := clampf(float(used) / maxf(1.0, float(budget)), 0.0, 1.0)
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(0, 0, w, 14), Color(0, 0, 0, 0.45))
		bar.draw_rect(Rect2(0, 0, roundf(w * f), 14), MobileKit.GOLD if used <= budget else Color("ff7a6a"))
		bar.draw_rect(Rect2(0, 0, w, 14), MobileKit.GOLD.darkened(0.4), false, 2.0))
	return bar


## Phone: the card odds by run level as a full page (the PC's loose odds sheet).
func _m_odds(root: Control) -> void:
	var vp := get_viewport_rect().size
	var under: Array = root.get_children()
	for c: Node in under:
		c.visible = false
	var page := ColorRect.new()
	page.color = MobileKit.BG
	page.size = vp
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(page)
	MobileKit.top_bar(page, vp.x, "Tỉ lệ thẻ khi lên cấp", func() -> void:
		for c: Node in under:
			c.visible = true
		page.queue_free(), [], Callable())
	MobileKit.overlay_back(page)   # Esc / Android back closes the page like its ◂
	var m := MobileKit.MARGIN
	var top := MobileKit.TOP_H + 24.0
	var pan := MobileKit.panel(page, Rect2(m, top, vp.x - 2 * m, vp.y - top - 24))
	var v := VBoxContainer.new()
	v.position = Vector2(32, 20)
	v.add_theme_constant_override("separation", 14)
	pan.add_child(v)
	v.add_child(MobileKit.para("Cấp trong trận càng cao càng dễ ra thẻ hiếm trở lên. Rương báu và rương vàng có tỉ lệ riêng.", vp.x - 2 * m - 64, 24, MobileKit.SOFT))
	var rr := CardRarity.load_default()
	var g := GridContainer.new()
	g.columns = 1 + UiKit.RARITY_ORDER.size()
	g.add_theme_constant_override("h_separation", 56)
	g.add_theme_constant_override("v_separation", 4)
	g.add_child(MobileKit.label("Cấp", 28, MobileKit.SOFT))
	for t: String in UiKit.RARITY_ORDER:
		var hd := HBoxContainer.new()
		hd.add_theme_constant_override("separation", 8)
		hd.add_child(UiKit.rarity_gem(t, 24.0))
		hd.add_child(MobileKit.label(String(UiKit.RARITY_NAME[t]), 28, UiKit.RARITY[t]))
		g.add_child(hd)
	for lv: int in [1, 5, 10, 15, 20, 25, 30]:
		g.add_child(MobileKit.label(str(lv), 28, MobileKit.TEXT))
		var w := rr.level_weights(lv)
		for t in UiKit.RARITY_ORDER.size():
			var c := MobileKit.label("%s%%" % UiKit._pct(float(w[t])), 28, UiKit.RARITY[UiKit.RARITY_ORDER[t]])
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			g.add_child(c)
	v.add_child(g)
	v.add_child(MobileKit.para("Thẻ chỉ số không giới hạn cấp: hết thẻ chiêu để nâng thì vẫn luôn có thẻ chỉ số.", vp.x - 2 * m - 64, 24))
