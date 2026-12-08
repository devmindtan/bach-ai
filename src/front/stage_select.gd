extends Node2D
## Stage and mode select (design/ux/stage-select.md, after Vampire Survivors' stage
## selection): game modes in a left column (Vượt ải; the coming ones shown locked),
## the mode's stages as a grid of regions x stages in the middle, the chosen stage's
## details on the right (boss, time, difficulty against stage 1, monsters, rewards,
## wins) and one main action, "Bắt đầu ▶". Esc / "Quay lại" go back to the lobby.
##
## Command line (after `--`), for shots: --force-slots is not needed (fixed mode
## uses the preview character), --stage-pick=N chooses stage N.

const LOBBY_SCENE := "res://src/lobby/lobby.tscn"
const RUN_SCENE := "res://src/front/loading.tscn"   # runs start through the light loading screen (user 2026-11-26)
const TILE := Vector2(56, 52)
const BOSS_GOLD := Color("f2c14e")
const TILE_LOCKED := Color("15121e")
const TILE_CLEARED := Color("1f3a26")

var _stages: Stages
var _monsters := {}
var _sheets := {}
var _slot: Slot
var _n := 1
var _mode := "campaign"   # "campaign" or "trials" (design/challenge.md)
var _ch := ""             # the challenge shown in trials mode
var _challenges: Challenges
var _scroll := Vector2.ZERO
var _layer: CanvasLayer
var _detail_layer: CanvasLayer   # the Chi tiết overlay (design/ux/stage-detail.md), null when closed
var _run_cfg := {}
var _species := {}   # species.json (design/species.md): the detail table names each monster's species


func _ready() -> void:
	Sfx.music("menu")
	_stages = Stages.load_default()
	_monsters = GameData.load_json("res://assets/data/monsters.json")
	var prefs := Prefs.current()
	if prefs.is_fixed():
		prefs.ensure_preview_slot()
	elif prefs.active_slot == null:
		prefs.ensure_slots()
	_slot = prefs.active_slot
	if _slot == null:
		get_tree().change_scene_to_file.call_deferred("res://src/front/characters.tscn")
		return
	_run_cfg = GameData.load_json("res://assets/data/run_config.json")
	_species = GameData.load_json("res://assets/data/species.json")
	_n = entry_stage(prefs.stage_target, _slot.unlocked(_stages.count()))
	_challenges = Challenges.load_default()
	_endless = Endless.load_default()
	if prefs.endless_target and _endless.is_open(_slot):
		_mode = "endless"
	if prefs.challenge_target != "" and _challenges.mode_open(_slot):
		_mode = "trials"
		_ch = prefs.challenge_target
	for a in OS.get_cmdline_user_args():
		if a == "--trials":   # shots of the challenge mode
			_mode = "trials"
		elif a == "--endless-mode":   # shots of Vô tận
			_mode = "endless"
	if _mode == "endless" and not _endless.is_open(_slot):   # locked: never open it, even from a flag
		_mode = "campaign"
	if _ch == "":
		_ch = _challenges.ids()[0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stage-pick="):
			_n = clampi(int(a.get_slice("=", 1)), 1, _stages.count())
	_build()
	if OS.get_cmdline_user_args().has("--stage-detail"):   # shots of the Chi tiết overlay
		_open_detail()


## True when this screen lays itself out over the whole phone width (the phone campaign page).
## The stage the page opens on: the newest open one (user 2026-12-05), whatever was played last.
static func entry_stage(_last: int, unlocked: int) -> int:
	return maxi(1, unlocked)


func full_width() -> bool:
	return UiMode.mobile()


func _draw() -> void:
	if full_width():
		return   # the phone screen draws in its layer (_build_mobile)
	Journal.draw_desk(self, get_viewport_rect().size)
	Journal.draw_book(self, Journal.BOOK)


## ↑ ↓ change the mode (web hint "↑ ↓ chế độ"), locked modes skipped; the map and seal keep ← →.
func _input(event: InputEvent) -> void:
	if _detail_layer != null or _mode == "trials" or not (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		return
	var order := ["campaign", "endless", "trials"]
	var open := {"campaign": true, "endless": _endless.is_open(_slot), "trials": _challenges.mode_open(_slot)}
	var d := 1 if event.is_action_pressed("ui_down") else -1
	var i := order.find(_mode)
	for _k in order.size():
		i = posmod(i + d, order.size())
		if open[order[i]]:
			break
	if order[i] != _mode:
		_mode = order[i]
		get_viewport().set_input_as_handled()
		_rebuild()


## The deck the run takes, left of the seal (design-web stage-deck A, chosen 2026-11-30): ◂ name ▸ and the deck's
## skill icons; Tab or the arrows switch, kept as the slot's active deck.
func _deck_switch(root: Control) -> void:
	if _slot == null:
		return
	var cls0: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
	var ups: Array = GameData.load_json("res://assets/data/" + String(cls0.get("upgrades", ""))).get("upgrades", [])
	var dcfg: Dictionary = CardTree.load_default().data.get("deck", {})
	while _slot.decks.size() < int(dcfg.get("slots", 3)):   # like the deck screen: missing decks start as the default
		_slot.decks.append({"name": "Bộ %d" % (_slot.decks.size() + 1),
			"cards": Deck.default_cards(ups, (cls0.get("start_skills", {}) as Dictionary).keys(), dcfg)})
	_slot.deck_active = clampi(_slot.deck_active, 0, _slot.decks.size() - 1)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.position = Vector2(RIGHT_PAGE.position.x, RIGHT_PAGE.end.y - 64)
	root.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	var prev := Journal.link("◂", 20)
	prev.pressed.connect(func() -> void: _cycle_deck(-1))
	row.add_child(prev)
	var d: Dictionary = _slot.decks[_slot.deck_active]
	var nm := String(d.get("name", "")).strip_edges()
	row.add_child(Journal.ink(nm if nm != "" else "Bộ %d" % (_slot.deck_active + 1), 18))
	var nxt := Journal.link("▸", 20)
	nxt.pressed.connect(func() -> void: _cycle_deck(1))
	row.add_child(nxt)
	row.add_child(Journal.ink("(Tab)", 14, Journal.INK_SOFT))
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 3)
	col.add_child(icons)
	var cls: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
	var skills := {}
	for u: Dictionary in GameData.load_json("res://assets/data/" + String(cls.get("upgrades", ""))).get("upgrades", []):
		if String(u.get("kind", "")) == "skill":
			skills[String(u["id"])] = true
	for id: Variant in d.get("cards", []):
		if not skills.has(String(id)):
			continue
		# the icons are cream (#f2e6c8): on the cream page they vanished (user 2026-12-01), so each sits on an ink chip
		var chip := PanelContainer.new()
		var sb := Journal._flat(Journal.INK, Journal.INK_SOFT, 1)
		sb.set_content_margin_all(2)
		chip.add_theme_stylebox_override("panel", sb)
		var t := TextureRect.new()
		t.texture = UiIcons.texture(String(id))
		t.custom_minimum_size = Vector2(18, 18)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chip.add_child(t)
		icons.add_child(chip)


func _cycle_deck(step: int) -> void:
	_slot.deck_active = posmod(_slot.deck_active + step, _slot.decks.size())
	if not Prefs.current().is_fixed():
		Prefs.current().slot_store().save(_slot)
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB and _slot != null and _slot.decks.size() > 1:
		_cycle_deck(1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_D and _mode == "campaign":
		if _detail_layer != null:   # D opens and closes the Chi tiết sheet (web proposal)
			_close_detail()
		else:
			_open_detail()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and _detail_layer != null:
		_close_detail()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(LOBBY_SCENE)
	elif _mode == "campaign" and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Q, KEY_E]:
		var regs := _stages.regions()   # Q / E: the previous / next region (its first stage, if open)
		var i := regs.find(_stages.region(_n))
		var r: Dictionary = regs[(i + (1 if event.keycode == KEY_E else regs.size() - 1)) % regs.size()]
		_n = clampi(int(r.get("from", 1)), 1, _slot.unlocked(_stages.count()))
		_rebuild()


func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_build()


const LEFT_PAGE := Rect2(110, 74, 470, 572)
const RIGHT_PAGE := Rect2(660, 74, 470, 572)
const MAP := Rect2(110, 150, 470, 420)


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
	var hint := Journal.ink({"campaign": "← → chọn ải · Q / E đổi vùng · ↑ ↓ chế độ · Tab đổi bộ thẻ · Enter vào trận · Esc về sổ",
		"trials": "↑ ↓ chọn thử thách · Tab đổi bộ thẻ · Enter vào trận · Esc về sổ", "endless": "Tab đổi bộ thẻ · Enter vào trận · Esc về sổ"}.get(_mode, ""), 15, Journal.PAPER)
	hint.position = Vector2(Journal.BOOK.position.x, Journal.BOOK.end.y + 14)
	root.add_child(hint)
	# right page top: the three modes as ink pills (locked ones faded, with what opens them)
	var modes := HBoxContainer.new()
	modes.position = RIGHT_PAGE.position + (Vector2(0, 78) if _mode == "campaign" else Vector2.ZERO)   # web: under the stage heading
	modes.size = Vector2(RIGHT_PAGE.size.x, 34)
	modes.add_theme_constant_override("separation", 6)
	root.add_child(modes)
	var t_open := _challenges.mode_open(_slot)
	var e_open := _endless.is_open(_slot)
	for m in [["campaign", "Thường", true, ""], ["endless", "Vô tận", e_open, "Mở khi vượt ải %d" % _endless.unlock()],
			["trials", "Thử thách", t_open, "Mở khi vượt ải %d" % _challenges.mode_unlock()]]:
		var b := _ink_pill(String(m[1]), _mode == m[0], bool(m[2]))
		if not bool(m[2]):
			b.tooltip_text = String(m[3])
		b.pressed.connect(func() -> void:
			_mode = String(m[0])
			_rebuild())
		b.add_theme_font_size_override("font_size", 20)
		b.custom_minimum_size = Vector2(0, 28)
		modes.add_child(b)
	if _mode == "trials":
		_build_trials(root)
		return
	if _mode == "endless":
		_build_endless(root)
		return
	# left page: the region's name, region tabs, the map of its ten stages
	var r := _stages.region(_n)
	var title := Journal.ink(String(r.get("name", "")), 44)
	title.position = LEFT_PAGE.position + Vector2(0, -8)
	root.add_child(title)
	var from := int(r.get("from", 1))
	var to := int(r.get("to", 10))
	var sub := Journal.ink("Ải %d–%d · trùm ở Ải %d" % [from, to, to], 19, Journal.INK_RED)
	sub.position = LEFT_PAGE.position + Vector2(2, 48)
	root.add_child(sub)
	var unlocked := _slot.unlocked(_stages.count())
	# the regions are bookmark ribbons on the book's edge (web .ribbons), locked ones too (they say nothing opens)
	var regs := _stages.regions()
	var names := regs.map(func(rg: Dictionary) -> String: return String(rg.get("name", "")))
	var here := regs.find(r)
	var locks := regs.map(func(rg: Dictionary) -> String:   # a region not reached yet is locked (user 2026-11-26)
		var rf := int(rg.get("from", 1))
		return "" if rf <= unlocked else "Mở khi vượt ải %d" % (rf - 1))
	Journal.ribbons(root, names, [Color("6a8a3a"), Color("3a5a3a"), Color("5a6a2a")], here, func(i: int) -> void:
		var rf := int(regs[i].get("from", 1))
		if rf <= unlocked:
			_n = rf
			_rebuild(), locks)
	var chosen_tile := _map(root, from, to, unlocked)
	# right page (web screen-stages-journal): the heading, its status, the modes, the region's monsters, a ledger
	var boss := _stages.is_boss(_n)
	var h2 := Journal.ink(("Trùm · " if boss else "") + "Ải %d" % _n, 32)
	var under := StyleBoxFlat.new()
	under.bg_color = Color(0, 0, 0, 0)
	under.border_color = Journal.INK
	under.border_width_bottom = 3
	h2.add_theme_stylebox_override("normal", under)
	h2.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	h2.position = RIGHT_PAGE.position + Vector2(0, -8)
	root.add_child(h2)
	var first := not _slot.won(_n)
	var status := "Chưa mở: qua Ải %d trước" % (_n - 1) if _n > unlocked else ("Lần đầu: thưởng đá nhiều hơn" if first else "Đã qua")
	var stl := Journal.ink(status, 22, Journal.INK_RED)
	stl.position = RIGHT_PAGE.position + Vector2(0, 42)
	root.add_child(stl)
	var col := VBoxContainer.new()
	col.position = RIGHT_PAGE.position + Vector2(0, 116)
	col.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	col.add_theme_constant_override("separation", 0)
	root.add_child(col)
	var mh := HBoxContainer.new()
	col.add_child(mh)
	var ml := Journal.ink("Quái trong vùng", 22, Journal.INK_SOFT)
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mh.add_child(ml)
	var more := Button.new()   # web proposal (approved 2026-11-26): an underlined red-ink link, D opens the sheet
	more.text = "Chi tiết ▸ (D)"
	more.flat = true
	more.focus_mode = Control.FOCUS_NONE
	more.add_theme_font_size_override("font_size", 20)
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0)
	line.border_color = Journal.INK_RED
	line.border_width_bottom = 2
	for stn in ["normal", "hover", "pressed"]:
		more.add_theme_stylebox_override(stn, line)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		more.add_theme_color_override(k, Journal.INK_RED)
	more.pressed.connect(_open_detail)
	mh.add_child(more)
	var st := _stages.load_stage(_n)
	var mons := HBoxContainer.new()
	mons.add_theme_constant_override("separation", 10)
	col.add_child(mons)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	for id: String in stage_monsters(st, _monsters).slice(0, 6):
		var box := _monster_box(id)
		box.custom_minimum_size = Vector2(64, 64)
		mons.add_child(box)
	var dur := int(st.get("duration", 300))
	var rw_first := _stages.rewards(_n, true)
	var rw_again := _stages.rewards(_n, false)
	col.add_child(Journal.ledger("", "Thời gian", "%02d:%02d" % [dur / 60, dur % 60], 20))
	col.add_child(Journal.ledger("", "Vàng khi thắng", str(int(rw_first["gold"])), 20))
	col.add_child(Journal.ledger("", "Đá", str(int(rw_first["gems"] if first else rw_again["gems"])), 20))
	var dl := Journal.ink("Độ khó so với Ải 1", 22, Journal.INK_SOFT)   # web proposal: difficulty on the page
	col.add_child(dl)
	for row in [["Máu quái", _stages.hp_mul(_n)], ["Sát thương quái", _stages.damage_mul(_n)], ["Mật độ quái", _stages.rate_mul(_n)]]:
		col.add_child(Journal.ledger("", String(row[0]), ("x%.2f" % float(row[1])).replace(".", ","), 20))
	var start := Journal.seal("Vào trận ▶", Vector2(240, 62), 26)
	start.set_meta("sfx", "")   # ui_start instead of a click
	start.position = RIGHT_PAGE.end - Vector2(240, 62)
	start.disabled = _n > unlocked
	start.pressed.connect(_start)
	root.add_child(start)
	_deck_switch(root)
	if not start.disabled:
		start.call_deferred("grab_focus")
	elif chosen_tile != null:
		chosen_tile.call_deferred("grab_focus")


## The region's stages as squares on a dashed ink road (two rows of five, the second running back), the boss stage
## bigger; won ones red ink, the chosen one ink with a gold frame, locked ones faded. Returns the chosen one.
func _map(root: Control, from: int, to: int, unlocked: int) -> Button:
	var pts := []
	var n := to - from + 1
	for k in n:
		var row := k / 5
		var col := k % 5
		var x := 50.0 + col * 92.0 if row % 2 == 0 else 418.0 - col * 92.0
		pts.append(MAP.position + Vector2(x, 70.0 + row * 200.0 + sin(k * 1.3) * 34.0))
	var road := Control.new()
	road.position = Vector2.ZERO
	road.size = root.size
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(road)
	road.draw.connect(func() -> void:
		var path := []   # the turn between the rows bends out past the page edge's side, clear of the labels
		for i in pts.size():
			path.append(pts[i])
			if i % 5 == 4 and i + 1 < pts.size():
				path.append(pts[i] + Vector2(44, 0))
				path.append(pts[i + 1] + Vector2(44, 0))
		for i in path.size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var d := a.distance_to(b)
			var s := 0.0
			while s < d:
				road.draw_line(a.lerp(b, s / d), a.lerp(b, minf(s + 8.0, d) / d), Journal.INK, 3.0)
				s += 16.0)
	var chosen: Button = null
	for k in n:
		var st := from + k
		var boss := _stages.is_boss(st)
		var locked := st > unlocked
		var won := _slot.won(st)
		var on := st == _n
		var half := 22.0 if boss else 16.0
		var b := Button.new()
		b.position = pts[k] - Vector2(half, half)
		b.custom_minimum_size = Vector2(half, half) * 2.0
		b.size = b.custom_minimum_size
		b.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
		b.disabled = locked
		for sname in ["normal", "hover", "focus", "pressed", "disabled"]:
			var lit: bool = on or sname in ["hover", "focus", "pressed"]
			var sb := StyleBoxFlat.new()
			sb.bg_color = Journal.INK if on else (Journal.SEAL if won else Journal.PAPER)
			sb.border_color = Journal.GOLD if lit else Journal.INK
			sb.set_border_width_all(4 if lit else 3)
			if sname == "disabled":   # solid paper with a padlock, not faded (user 2026-11-28: "khoá thì phải hiển thị khóa")
				sb.bg_color = Journal.PAPER
				sb.border_color = Journal.INK_SOFT
			b.add_theme_stylebox_override(sname, sb)
		Tip.attach(b, "Ải %d" % st, ("Vượt ải %d để mở." % (st - 1)) if locked else ("Đã vượt %d lần." % int(_slot.wins.get(str(st), 0)) if won else "Chưa vượt."),
			Journal.INK_RED, "skull" if boss else "", "Ải trùm" if boss else String(_stages.region(st).get("name", "")))
		b.pressed.connect(func() -> void:
			_n = st
			_rebuild())
		b.focus_entered.connect(func() -> void:
			if _n != st:
				_n = st
				_rebuild())
		b.mouse_entered.connect(func() -> void:
			if not locked:
				b.grab_focus())
		root.add_child(b)
		if locked:
			var lk := TextureRect.new()
			lk.texture = UiKit.vector_texture("res://assets/icons/lobby/nav_lock.svg", 18)
			lk.position = Vector2(half - 9, half - 9)
			lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lk.modulate = Journal.INK_SOFT
			b.add_child(lk)
		elif boss:
			var ic := UiKit.icon("skull", 24.0)
			ic.position = Vector2(half - 12, half - 12)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ic)
		var lab := Journal.ink(("Trùm %d" if boss else "Ải %d") % st, 19, Journal.INK_SOFT if locked else (Journal.INK_RED if on else Journal.INK))
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.custom_minimum_size = Vector2(90, 0)
		lab.position = pts[k] + Vector2(-45, half + 2)
		root.add_child(lab)
		if on:
			chosen = b
	return chosen


## A small ink tab (modes, regions): ink-filled when [param on], faded when not [param open].
func _ink_pill(text: String, on: bool, open: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 32)
	b.focus_mode = Control.FOCUS_ALL if open else Control.FOCUS_NONE
	b.disabled = not open
	b.add_theme_font_size_override("font_size", 18)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Journal.INK if on else Color(0, 0, 0, 0)
		sb.border_color = Journal.INK_RED if st in ["hover", "focus"] else (Journal.DOTS if st == "disabled" else Journal.INK)
		sb.set_border_width_all(2)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Journal.PAPER if on else Journal.INK)
	b.add_theme_color_override("font_disabled_color", Journal.DOTS)
	for k in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Journal.GOLD if on else Journal.INK_RED)
	return b


func _mode_button(name: String, line: String, open: bool, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 64)
	b.focus_mode = Control.FOCUS_ALL if open else Control.FOCUS_NONE
	var bg := UiKit.PANEL_HOVER if on else (UiKit.PANEL if open else UiKit.PANEL_DARK)
	var border := Color.WHITE if on else (UiKit.GOLD if open else Color("4a4458"))
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, UiKit.style(bg, 10, border, 3 if on else 2))
	b.disabled = not open
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_top = 8
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UiKit.label(name, 20, UiKit.TEXT if open else Color("6a6478")))
	v.add_child(UiKit.label(line, 13, UiKit.MUTED if open else Color("5a5468")))
	b.pressed.connect(cb)
	return b


## A stage tile: the number centred from the font size, a check when won, a gold
## frame and a skull on boss stages, a white frame when chosen; dim when locked.
func _tile(n: int, locked: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = TILE
	b.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	var won := _slot.won(n)
	var boss := _stages.is_boss(n)
	var chosen := n == _n
	var bg := TILE_LOCKED if locked else (TILE_CLEARED if won else UiKit.PANEL)
	var border := BOSS_GOLD if boss else (Color("5f9a5a") if won else UiKit.GOLD)
	if locked:
		border = Color("6a5a2a") if boss else Color("3a3448")
	if chosen:
		border = Color.WHITE
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, UiKit.style(bg, 4, border, 3 if boss or chosen else 2))
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, UiKit.style(UiKit.PANEL_HOVER, 4, Color.WHITE, 3))
	b.disabled = locked
	Tip.attach(b, "Ải %d" % n, ("Vượt ải %d để mở." % (n - 1)) if locked else ("Đã vượt %d lần." % int(_slot.wins.get(str(n), 0)) if won else "Chưa vượt."),
		BOSS_GOLD if boss else UiKit.GOLD, "skull" if boss else "", "Ải boss" if boss else String(_stages.region(n).get("name", "")))
	b.pressed.connect(func() -> void:
		_n = n
		_rebuild())
	var art := Control.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	art.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		var sz := 20
		var txt := str(n)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var base := (TILE.y + font.get_ascent(sz) - font.get_descent(sz)) * 0.5
		art.draw_string(font, Vector2((TILE.x - w) * 0.5 + 1, base + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UiKit.SHADOW)
		art.draw_string(font, Vector2((TILE.x - w) * 0.5, base), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("5a5468") if locked else UiKit.TEXT)
		if won:
			art.draw_string(font, Vector2(5, 4 + font.get_ascent(12)), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8fd08a"))
		if boss:
			var tex := UiIcons.texture("skull")
			if tex != null:
				art.draw_texture_rect(tex, Rect2(TILE.x - 19, 4, 14, 14), false, Color(1, 1, 1, 0.35) if locked else Color.WHITE))
	return b


## The chosen stage: name and region, boss, time, difficulty against stage 1,
## monsters, rewards, wins.
func _detail(panel: PanelContainer, unlocked: int) -> void:
	var st := _stages.load_stage(_n)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var name := UiKit.label("Ải %d" % _n, 30, UiKit.TEXT)
	v.add_child(name)
	var sub := String(st.get("name", ""))
	if sub != String(st.get("region", "")):
		sub = "%s · %s" % [sub, String(st.get("region", ""))]
	var sl := UiKit.label(sub, 16, UiKit.GOLD)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sl)
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 18)
	v.add_child(tags)
	var dur := int(st.get("duration", 300))
	tags.add_child(UiKit.stat("clock", "%02d:%02d" % [dur / 60, dur % 60], "Thời gian trụ", 16))
	if _stages.is_boss(_n):
		tags.add_child(UiKit.stat("skull", "BOSS", "Ải có boss: hạ boss là thắng", 16))
	if _n > unlocked:
		v.add_child(UiKit.label("Chưa mở: vượt ải %d trước." % (_n - 1), 15, Color("ff9a9a")))
	# difficulty against stage 1
	v.add_child(UiKit.label("Độ khó (so với ải 1)", 15, UiKit.MUTED))
	var diff := GridContainer.new()
	diff.columns = 2
	diff.add_theme_constant_override("h_separation", 24)
	diff.add_theme_constant_override("v_separation", 2)
	v.add_child(diff)
	for row in [["Máu quái", _stages.hp_mul(_n)], ["Sát thương quái", _stages.damage_mul(_n)], ["Mật độ quái", _stages.rate_mul(_n)]]:
		diff.add_child(UiKit.label(row[0], 15, UiKit.TEXT))
		var val := UiKit.label(UiKit.dec("x%.2f", float(row[1])), 15, UiKit.TEXT)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		diff.add_child(val)
	# monsters in this stage
	var mh := HBoxContainer.new()
	var ml := UiKit.label("Quái xuất hiện", 15, UiKit.MUTED)
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ml.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(ml)
	mh.add_child(UiKit.button("Chi tiết", _open_detail, Vector2(96, 30), 15))   # design/ux/stage-detail.md
	v.add_child(mh)
	v.add_child(_monster_row(st))
	# rewards and wins
	v.add_child(UiKit.label("Phần thưởng khi thắng", 15, UiKit.MUTED))
	var first := _stages.rewards(_n, true)
	var again := _stages.rewards(_n, false)
	var rw := HBoxContainer.new()
	rw.add_theme_constant_override("separation", 18)
	v.add_child(rw)
	var won_count := int(_slot.wins.get(str(_n), 0))
	rw.add_child(UiKit.stat("coin", str(int(first["gold"])), "Vàng mỗi lần thắng", 16))
	rw.add_child(UiKit.stat("gem", str(int(again["gems"] if won_count > 0 else first["gems"])),
		"Đá: lần đầu %d, các lần sau %d" % [int(first["gems"]), int(again["gems"])], 16))
	var note := "Đã vượt %d lần" % won_count if won_count > 0 else "Chưa vượt: lần đầu được %d đá" % int(first["gems"])
	v.add_child(UiKit.label(note, 14, UiKit.MUTED))


## A monster's first frame in a small box; the tooltip names it.
## The stage's monsters, one box each, at most MONSTER_ROW boxes: more show the first ones and a "+k" box
## (user 2026-11-22: a sixth monster spilled past the panel edge); the "+k" tip names the rest.
const MONSTER_ROW := 5


func _monster_row(st: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var ids := stage_monsters(st, _monsters)
	var shown := ids if ids.size() <= MONSTER_ROW else ids.slice(0, MONSTER_ROW - 1)
	for id: String in shown:
		row.add_child(_monster_box(id))
	if ids.size() > shown.size():
		var rest := ids.slice(shown.size())
		var more := UiKit.panel(UiKit.PANEL_DARK, 4)
		more.custom_minimum_size = Vector2(44, 44)
		var l := UiKit.label("+%d" % rest.size(), 16, UiKit.GOLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		more.add_child(l)
		Tip.attach(more, "Còn %d loại quái" % rest.size(), ", ".join(rest.map(func(id: String) -> String: return String(_monsters[id].get("name", id)))), UiKit.GOLD, "", "Quái vật")
		row.add_child(more)
	return row


## Monster ids of a stage's waves, in order of first appearance, known ones only.
static func stage_monsters(st: Dictionary, monsters: Dictionary) -> Array:
	var seen := []
	for w: Dictionary in st.get("waves", []):
		var id := String(w.get("monster", "")).get_slice("@", 0)
		if id != "" and not seen.has(id) and monsters.has(id):
			seen.append(id)
	return seen


func _monster_box(id: String, dark := false) -> Control:
	var m: Dictionary = _monsters[id]
	var sprite := String(m.get("sprite", id))
	if not _sheets.has(sprite):
		_sheets[sprite] = SpriteSheet.load_dir("res://assets/sprites/custom/" + sprite, sprite)
	var sheet: SpriteSheet = _sheets[sprite]
	var c := Control.new()
	c.custom_minimum_size = Vector2(44, 44)   # six to a row: more wrapped under the Bắt đầu button
	c.clip_contents = true
	Tip.attach(c, String(m.get("name", id)), "", UiKit.GOLD, "", "Quái vật")
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), MobileKit.NODE if dark else Journal.SKETCH)   # a sketch box on the page
		c.draw_rect(Rect2(Vector2.ZERO, c.size), MobileKit.CHIP_RIM if dark else Journal.INK, false, 3.0 if dark else 2.0)
		if sheet == null:
			return
		# whole-number scale from the body radius, the body centred in the box
		var body := SpriteHitbox.body(sheet, Vector2.ZERO, 1.0)
		var r := body.radius if body != null else 8.0
		var k := clampf(floorf(c.size.x * 0.4 / maxf(r, 1.0)), 1.0, 3.0)
		var off := body.center * k if body != null else Vector2(0, 8.0 * k)
		sheet.draw(c, sheet.animation_names()[0], 0.0, c.size * 0.5 + Vector2(0, 6) - off, k))
	return c


func _start() -> void:
	if _n > _slot.unlocked(_stages.count()):
		return
	Prefs.current().challenge_target = ""
	Prefs.current().endless_target = false
	Prefs.current().set_value("stage_target", _n)
	Sfx.play("ui_start")
	get_tree().change_scene_to_file(RUN_SCENE)


# --- Vô tận (design/endless.md) -------------------------------------------------------

var _endless: Endless


static func _mmss(sec: float) -> String:
	var t := int(sec)
	return "%02d:%02d" % [t / 60, t % 60]


## Vô tận: the rules on the left page; the stage it plays, the record and the seal on the right.
func _build_endless(root: Control) -> void:
	var base := _endless.base_stage(_slot.best, _stages)
	var left := VBoxContainer.new()
	left.position = LEFT_PAGE.position + Vector2(0, -8)
	left.size = LEFT_PAGE.size
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	left.add_child(Journal.ink("Vô tận", 44))
	left.add_child(Journal.ink("Sống càng lâu càng tốt", 22, Journal.INK_RED))
	for line in ["Chơi lại ải %d (%s) không giới hạn thời gian." % [base, String(_stages.region(base).get("name", ""))],
			"Hết %s là sang Vòng mới: quái quay lại từ đầu, máu +%d%%, sát thương +%d%% mỗi vòng." % [
				_mmss(float(_stages.load_stage(base).get("duration", 300.0))), roundi(float(_endless.data.get("cycle_hp", 1.0)) * 100),
				roundi(float(_endless.data.get("cycle_damage", 0.25)) * 100)],
			"Không có trùm, không tính vượt ải. Giữ vàng, Tinh hoa và Mảnh thẻ đã nhặt."]:
		var l := Journal.ink("·  " + line, 20)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(LEFT_PAGE.size.x, 0)
		left.add_child(l)
	var right := VBoxContainer.new()
	right.position = RIGHT_PAGE.position + Vector2(0, 54)
	right.size = Vector2(RIGHT_PAGE.size.x, 300)
	right.add_theme_constant_override("separation", 6)
	root.add_child(right)
	right.add_child(Journal.ink("Ải %d" % base, 40))
	right.add_child(Journal.ink(String(_stages.region(base).get("name", "")), 20, Journal.INK_RED))
	right.add_child(Journal.ledger("clock", "Kỷ lục", _mmss(_slot.endless_best) if _slot.endless_best > 0.0 else "Chưa có", 24))
	right.add_child(Journal.ledger("star", "Vòng mới mỗi", _mmss(float(_stages.load_stage(base).get("duration", 300.0))), 22))
	var start := Journal.seal("Vào trận ▶", Vector2(240, 62), 26)
	start.set_meta("sfx", "")
	start.position = RIGHT_PAGE.end - Vector2(240, 62)
	start.pressed.connect(func() -> void:
		Prefs.current().challenge_target = ""
		Prefs.current().endless_target = true
		Sfx.play("ui_start")
		get_tree().change_scene_to_file(RUN_SCENE))
	root.add_child(start)
	_deck_switch(root)
	start.call_deferred("grab_focus")


# --- challenge mode (design/challenge.md) ------------------------------------------

## Thử thách: the challenges down the left page, the chosen one and the seal on the right.
func _build_trials(root: Control) -> void:
	var col := VBoxContainer.new()
	col.position = LEFT_PAGE.position + Vector2(0, -8)
	col.size = LEFT_PAGE.size
	col.add_theme_constant_override("separation", 8)
	root.add_child(col)
	col.add_child(Journal.ink("Thử thách", 44))
	var sub := Journal.ink("Luật riêng, cày lại được; thắng nhận Tẩy Tủy Đan (đang có %d) để đặt lại cây kỹ năng." % _slot.pills, 18, Journal.INK_RED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(LEFT_PAGE.size.x, 0)
	col.add_child(sub)
	var chosen: Button = null
	# six challenges ran past the page (plan E3, 2026-12-05): the cards scroll, the focused one stays in view
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	for id in _challenges.ids():
		var card := _challenge_card(id)
		card.custom_minimum_size.x = LEFT_PAGE.size.x - 18   # room for the scroll bar
		cards.add_child(card)
		if id == _ch:
			chosen = card
	Journal.restyle(col)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.position = RIGHT_PAGE.position + Vector2(0, 50)
	panel.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	root.add_child(panel)
	_challenge_detail(panel)
	Journal.restyle(panel)
	var start := Journal.seal("Vào trận ▶", Vector2(240, 62), 26)
	start.set_meta("sfx", "")   # ui_start instead of a click
	start.position = RIGHT_PAGE.end - Vector2(240, 62)
	start.disabled = not _challenges.is_open(_slot, _ch)
	start.pressed.connect(func() -> void:
		Prefs.current().challenge_target = _ch
		Prefs.current().endless_target = false
		Sfx.play("ui_start")
		get_tree().change_scene_to_file(RUN_SCENE))
	root.add_child(start)
	_deck_switch(root)
	if not start.disabled:
		start.call_deferred("grab_focus")
	elif chosen != null:
		chosen.call_deferred("grab_focus")


func _challenge_card(id: String) -> Button:
	var c := _challenges.get_def(id)
	var open := _challenges.is_open(_slot, id)
	var on := id == _ch
	var wins := int(_slot.challenge_wins.get(id, 0))
	var b := Button.new()
	b.custom_minimum_size = Vector2(LEFT_PAGE.size.x, 124)
	b.focus_mode = Control.FOCUS_ALL
	var border := Color.WHITE if on else (UiKit.GOLD if open else Color("3a3448"))
	b.add_theme_stylebox_override("normal", UiKit.style(UiKit.PANEL if open else TILE_LOCKED, 12, border, 3 if on else 2))
	b.add_theme_stylebox_override("disabled", UiKit.style(TILE_LOCKED, 12, border, 2))
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, UiKit.style(UiKit.PANEL_HOVER, 12, Color.WHITE, 3))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -14
	h.offset_top = 12
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var box := UiKit.panel(UiKit.PANEL_DARK, 4, UiKit.GOLD if open else Color("3a3448"))
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiKit.icon("pill", 40.0)
	ic.modulate = Color.WHITE if open else Color(1, 1, 1, 0.35)
	box.add_child(ic)
	h.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var nm := UiKit.label(String(c.get("name", id)), 21, UiKit.TEXT if open else Color("6a6478"))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(nm)
	var right := ("Đã thắng %d lần" % wins) if wins > 0 else ("Chưa thắng" if open else "Mở khi vượt ải %d" % int(c.get("unlock", 0)))
	var rl := UiKit.label(right, 14, Color("8fd08a") if wins > 0 else UiKit.MUTED)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(rl)
	var dl := UiKit.label(String(c.get("desc", "")), 15, UiKit.TEXT if open else Color("6a6478"))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(LEFT_PAGE.size.x - 100, 0)
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(dl)
	var dur := int(c.get("duration", 300))
	var ml := UiKit.label("Ải %d  ·  %d phút  ·  Tẩy Tủy Đan +%d / +%d" % [
		int(c.get("base", 1)), dur / 60, int(_challenges.data.get("pills_first", 2)), int(_challenges.data.get("pills", 1))], 13, UiKit.MUTED)
	ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ml)
	b.disabled = not open
	b.pressed.connect(func() -> void:
		_ch = id
		_rebuild())
	return b


func _challenge_detail(panel: PanelContainer) -> void:
	var c := _challenges.get_def(_ch)
	var st := _challenges.build(_ch)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UiKit.label(String(c.get("name", _ch)), 30, UiKit.TEXT))
	var sl := UiKit.label("Dựa trên ải %d · %s" % [int(c.get("base", 1)), String(st.get("region", ""))], 16, UiKit.GOLD)
	v.add_child(sl)
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 18)
	v.add_child(tags)
	var dur := int(st.get("duration", 180))
	tags.add_child(UiKit.stat("clock", "%02d:%02d" % [dur / 60, dur % 60], "Thời gian trụ", 16))
	if bool(st.get("boss", false)):
		tags.add_child(UiKit.stat("skull", "BOSS", "Có boss; trụ tới hết giờ" if not bool(st.get("win_on_boss", true)) else "Hạ boss là thắng", 16))
	if not _challenges.is_open(_slot, _ch):
		v.add_child(UiKit.label("Chưa mở: vượt ải %d trước." % int(c.get("unlock", 0)), 15, Color("ff9a9a")))
	var d := UiKit.label(String(c.get("desc", "")), 15, UiKit.TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	v.add_child(UiKit.label("Độ khó (so với ải 1)", 15, UiKit.MUTED))
	var base := int(c.get("base", 1))
	var diff := GridContainer.new()
	diff.columns = 2
	diff.add_theme_constant_override("h_separation", 24)
	v.add_child(diff)
	for row in [["Máu quái", _stages.hp_mul(base) * float(st.get("hp_mul", 1.0))], ["Sát thương quái", _stages.damage_mul(base)]]:
		diff.add_child(UiKit.label(row[0], 15, UiKit.TEXT))
		var val := UiKit.label(UiKit.dec("x%.2f", float(row[1])), 15, UiKit.TEXT)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		diff.add_child(val)
	v.add_child(UiKit.label("Quái xuất hiện", 15, UiKit.MUTED))
	v.add_child(_monster_row(st))
	v.add_child(UiKit.label("Phần thưởng khi thắng", 15, UiKit.MUTED))
	var rw := HBoxContainer.new()
	rw.add_theme_constant_override("separation", 18)
	v.add_child(rw)
	var first := int(_slot.challenge_wins.get(_ch, 0)) == 0
	rw.add_child(UiKit.stat("pill", "+%d" % (int(_challenges.data.get("pills_first", 2)) if first else int(_challenges.data.get("pills", 1))), "Tẩy Tủy Đan", 16))
	rw.add_child(UiKit.stat("coin", "+%d" % int(_stages.rewards(base, false)["gold"]), "Vàng", 16))



# --- Chi tiết: the stage's monsters, time marks and rewards (design/ux/stage-detail.md, roadmap D2) ---

const EVENT_NAMES := {"ring": "Vòng thử thách", "collect": "Thu thập sao", "hunt": "Săn tinh anh",
	"tornado": "Lốc xoáy", "root_snare": "Rễ trói", "poison_tide": "Triều độc"}


## The stage's monsters for the detail table: [{id, name, hp, damage, speed, elite, boss}], hp and damage
## scaled by the stage ([param hp_mul], [param dmg_mul]), in order of first appearance.
static func detail_monsters(st: Dictionary, monsters: Dictionary, hp_mul: float, dmg_mul: float) -> Array:
	var out := []
	var elites := []
	for w: Dictionary in st.get("waves", []):
		var raw := String(w.get("monster", ""))
		if raw.get_slice("@", 1) == "elite":
			elites.append(raw.get_slice("@", 0))
	for id: String in stage_monsters(st, monsters):
		var m: Dictionary = monsters[id]
		out.append({"id": id, "name": String(m.get("name", id)), "hp": float(m.get("hp", 0)) * hp_mul,
			"damage": float(m.get("damage", 0)) * dmg_mul, "speed": float(m.get("speed", 0)),
			"elite": elites.has(id), "boss": bool(m.get("boss", false))})
	return out


## The events that can happen in stage [param n] (user 2026-12-05): the region's pool by name, none before
## [param min_stage], an event turned off in [param cfg_events] (enabled false) skipped. Rolled each run, so no time.
static func detail_events(region_events: Array, n: int, min_stage: int, cfg_events: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if n < min_stage:
		return out
	for ev: Dictionary in region_events:
		var kind := String(ev.get("kind", ""))
		var cfg_ev: Variant = cfg_events.get(kind, {})
		if cfg_ev is Dictionary and not bool(cfg_ev.get("enabled", true)):
			continue
		var nm := String(EVENT_NAMES.get(kind, ""))
		if nm != "" and not out.has(nm):
			out.append(nm)
	return out


## Time marks of the stage, sorted by time: [[seconds, text]]: a monster's first appearance, elite bursts and
## the boss. Region events have no time (rolled each run): [method detail_events] lists them.
static func detail_timeline(st: Dictionary, monsters: Dictionary) -> Array:
	var marks := []
	var seen := []
	for w: Dictionary in st.get("waves", []):
		var raw := String(w.get("monster", ""))
		var id := raw.get_slice("@", 0)
		if not monsters.has(id):
			continue
		var t := float(w.get("t_from", 0))
		var nm := String(monsters[id].get("name", id))
		if bool(monsters[id].get("boss", false)):
			marks.append([t, "BOSS: " + nm])
		elif raw.get_slice("@", 1) == "elite":
			marks.append([t, "%d %s tinh anh" % [int(w.get("burst", 1)), nm]])
		elif not seen.has(id):
			seen.append(id)
			if t > 0.0:
				marks.append([t, nm + " bắt đầu xuất hiện"])
	marks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return marks


## "Nhầy · yếu Lửa · kháng Vật lý" for species [param sid] (design/species.md), "" without one.
static func species_line(sid: String, table: Dictionary) -> String:
	var sp: Dictionary = table.get("species", {}).get(sid, {})
	if sp.is_empty():
		return ""
	var names: Dictionary = table.get("elements", {})
	var parts := [String(sp.get("name", sid))]
	if not sp.get("weak", []).is_empty():
		parts.append("yếu " + ", ".join(sp["weak"].map(func(e: String) -> String: return String(names.get(e, e)))))
	if not sp.get("resist", []).is_empty():
		parts.append("kháng " + ", ".join(sp["resist"].map(func(e: String) -> String: return String(names.get(e, e)))))
	return " · ".join(parts)


## Chi tiết, direction B the user picked (design-web screen-stages-journal ?view=detail-b, 2026-11-26): a slip pinned
## over the right page, the map still in view: the stage's monsters as chips (scaled hp and damage) and its time marks
## on an ink line. D / Esc close it.
## Whether the PC paper Chi tiết sheet may open: not on a phone, where it covered the phone page in another style
## (Android step 0, E2); a phone Chi tiết waits for its design-web page.
static func detail_sheet_allowed(mobile: bool) -> bool:
	return not mobile


func _open_detail() -> void:
	if _detail_layer != null or not detail_sheet_allowed(UiMode.mobile()):
		return
	var st := _stages.load_stage(_n)
	_detail_layer = CanvasLayer.new()
	_detail_layer.layer = 5
	add_child(_detail_layer)
	var slip := Rect2(640, 56, 500, 610)
	var root := Control.new()
	root.size = get_viewport_rect().size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_layer.add_child(root)
	var paper := Control.new()
	paper.position = slip.position
	paper.size = slip.size
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.draw.connect(func() -> void:
		paper.draw_rect(Rect2(Vector2(0, 6), slip.size), Color(0, 0, 0, 0.45))
		paper.draw_rect(Rect2(Vector2.ZERO, slip.size), Journal.PAPER)
		paper.draw_rect(Rect2(Vector2.ZERO, slip.size), Journal.EDGE, false, 3.0)
		paper.draw_circle(Vector2(slip.size.x * 0.5, 0), 8.0, Color("5a0c08"))
		paper.draw_circle(Vector2(slip.size.x * 0.5, 0), 6.0, Journal.SEAL))
	root.add_child(paper)
	var v := VBoxContainer.new()
	v.position = Vector2(26, 22)
	v.custom_minimum_size = Vector2(slip.size.x - 52, 0)
	v.add_theme_constant_override("separation", 4)
	paper.add_child(v)
	v.add_child(Journal.ink("Chi tiết · %sẢi %d" % ["Trùm · " if _stages.is_boss(_n) else "", _n], 28))
	v.add_child(Journal.ink(String(_stages.region(_n).get("name", "")), 20, Journal.INK_RED))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	v.add_child(chips)
	for m: Dictionary in detail_monsters(st, _monsters, _stages.hp_mul(_n), _stages.damage_mul(_n)):
		chips.add_child(_chip(m))
	var line := Control.new()   # the time marks on an ink line, a dot each (elites and the boss red)
	var marks := detail_timeline(st, _monsters)
	line.custom_minimum_size = Vector2(slip.size.x - 52, 22.0 * marks.size() + 8)
	v.add_child(line)
	line.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		line.draw_rect(Rect2(12, 4, 3, 22.0 * marks.size()), Journal.INK)
		for i in marks.size():
			var t := int(marks[i][0])
			var txt := String(marks[i][1])
			var col := Color("3a6aaa") if txt.begins_with("Sự kiện") else (Journal.INK_RED if (txt.begins_with("BOSS") or txt.contains("tinh anh")) else Journal.INK)
			var y := 16.0 + 22.0 * i
			line.draw_circle(Vector2(13.5, y), 5.0, col)
			line.draw_string(font, Vector2(30, y + 6), "%02d:%02d" % [t / 60, t % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Journal.INK_SOFT)
			line.draw_string(font, Vector2(86, y + 6), txt.replace("BOSS: ", "Trùm: "), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col))
	var ev_cfg: Dictionary = _run_cfg.get("events", {})
	var evs := detail_events(_stages.region(_n).get("events", []), _n, int(ev_cfg.get("min_stage", 0)), ev_cfg)
	if not evs.is_empty():   # rolled each run: what can happen, not when
		var ev_line := Journal.ink("Sự kiện có thể gặp: " + ", ".join(evs), 17, Color("3a6aaa"))
		ev_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ev_line.custom_minimum_size.x = slip.size.x - 52
		v.add_child(ev_line)
	var close := Journal.ink("D / Esc đóng", 18, Journal.INK_SOFT)
	close.position = slip.size - Vector2(126, 34)
	paper.add_child(close)


## A monster chip on the detail slip: its first frame, name and scaled hp / damage; the tooltip has its species.
func _chip(m: Dictionary) -> Control:
	var c := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Journal.SKETCH
	sb.border_color = Journal.INK_RED if m["boss"] else Journal.INK
	sb.set_border_width_all(3)
	sb.set_content_margin_all(4)
	sb.content_margin_right = 8
	c.add_theme_stylebox_override("panel", sb)
	c.custom_minimum_size = Vector2(144, 0)
	c.tooltip_text = species_line(String(_monsters[m["id"]].get("species", "")), _species) + (" · có tinh anh" if m["elite"] else "")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	c.add_child(h)
	var pic := _monster_box(String(m["id"]))
	pic.custom_minimum_size = Vector2(36, 36)
	h.add_child(pic)
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	h.add_child(t)
	t.add_child(Journal.ink(String(m["name"]), 15, Journal.INK_RED if m["elite"] or m["boss"] else Journal.INK))
	t.add_child(Journal.ink("♥%d  ⚔%d" % [roundi(m["hp"]), roundi(m["damage"])], 14, Journal.INK_SOFT))
	return c


func _close_detail() -> void:
	if _detail_layer != null:
		_detail_layer.queue_free()
		_detail_layer = null


## The phone stage select, direction 1 "Thanh đáy" (design-web screen-mobile-tabbar.html?s=stage, user 2026-12-05):
## top bar with ◂, region chips, the region's ten stages as big squares, the detail panel with the modes, monsters,
## rewards and "Vào trận". Vô tận / Thử thách swap the left side (rules / challenge list) and the facts.
func _build_mobile(root: Control) -> void:
	var vp := get_viewport_rect().size
	var m := MobileKit.MARGIN
	MobileKit.background(root, vp)
	var purse: Array = [["coin", str(_slot.gold), "Vàng"], ["gem", str(_slot.gems), "Đá (quay đồ)"]]
	MobileKit.top_bar(root, vp.x, {"endless": "Vô tận", "trials": "Thử thách"}.get(_mode, "Chọn ải"), func() -> void: get_tree().change_scene_to_file(LOBBY_SCENE), purse,
		func() -> void: _mobile_settings(root))
	var unlocked := _slot.unlocked(_stages.count())
	var det_w := 576.0
	var left_w := vp.x - 2 * m - 28 - det_w
	var chosen: Button = null
	if _mode == "campaign":
		chosen = _m_campaign_left(root, left_w, unlocked)
	elif _mode == "endless":
		_m_endless_left(root, left_w)
	else:
		chosen = _m_trials_left(root, left_w)
	_m_detail(root, det_w, unlocked, chosen)


## The phone campaign page's left side: region chips and the region's stages as big squares.
func _m_campaign_left(root: Control, left_w: float, unlocked: int) -> Button:
	var vp := get_viewport_rect().size
	var m := MobileKit.MARGIN
	var r := _stages.region(_n)
	var from := int(r.get("from", 1))
	var to := int(r.get("to", 10))
	# region chips
	var regs := _stages.regions()
	var rx := m
	for rg: Dictionary in regs:
		var rf := int(rg.get("from", 1))
		var open := rf <= unlocked
		var on := rg == r
		var nb := MobileKit.box(MobileKit.PANEL_IN if on else MobileKit.PANEL, MobileKit.GOLD if on else MobileKit.CHIP_RIM)
		var name := String(rg.get("name", ""))
		var w := 56.0 + name.length() * 17.0 + (44.0 if not open else 0.0)
		var b := MobileKit.button(Rect2(rx, 124, w, 88), nb, MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD),
			func() -> void:
				if open:
					_n = rf
					_rebuild())
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not open:
			h.add_child(MobileKit.icon("nav_lock", 36))
		h.add_child(MobileKit.label(name, 34, MobileKit.GOLD if on else (MobileKit.TEXT if open else MobileKit.OFF)))
		b.add_child(h)
		root.add_child(b)
		rx += w + 12
	# the stage squares
	var path := MobileKit.panel(root, Rect2(m, 236, left_w, vp.y - 236 - 36))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.position = Vector2(24, 24)
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	path.add_child(grid)
	var nw := (left_w - 48 - 4 * 20) / 5.0
	var nh := (path.size.y - 48 - 20) / 2.0
	var chosen: Button = null
	for n in range(from, to + 1):
		var open := n <= unlocked
		var on := n == _n
		var bg := MobileKit.PANEL_IN if open else MobileKit.NODE
		var nbox := MobileKit.box(bg, MobileKit.GOLD if on else (MobileKit.RIM if open else MobileKit.CHIP_RIM), 6 if on else 4)
		var b := MobileKit.button(Rect2(0, 0, nw, nh), nbox, MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 6),
			func() -> void:
				_n = n
				_rebuild())
		b.custom_minimum_size = Vector2(nw, nh)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 8)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := MobileKit.icon("nav_stages" if open else "nav_lock", 56)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not open:
			ic.modulate = Color(0.5, 0.5, 0.5)
		col.add_child(ic)
		var l := MobileKit.label("Trùm" if _stages.is_boss(n) else "Ải %d" % n, 34, MobileKit.GOLD if open else MobileKit.OFF)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		b.add_child(col)
		grid.add_child(b)
		if on:
			chosen = b
	return chosen


## The phone Vô tận rules on the left.
func _m_endless_left(root: Control, left_w: float) -> void:
	var vp := get_viewport_rect().size
	var base := _endless.base_stage(_slot.best, _stages)
	var p := MobileKit.panel(root, Rect2(MobileKit.MARGIN, 124, left_w, vp.y - 124 - 36))
	var col := MobileKit.scroll_list(p, Rect2(28, 20, left_w - 40, p.size.y - 40), 14)
	col.add_child(MobileKit.label("Sống càng lâu càng tốt", 40, MobileKit.GOLD))
	var dur := float(_stages.load_stage(base).get("duration", 300.0))
	for line in ["Chơi lại Ải %d (%s), không giới hạn thời gian." % [base, String(_stages.region(base).get("name", ""))],
			"Hết %s là sang Vòng mới: quái quay lại từ đầu, máu +%d%%, sát thương +%d%% mỗi vòng." % [
				_mmss(dur), roundi(float(_endless.data.get("cycle_hp", 1.0)) * 100),
				roundi(float(_endless.data.get("cycle_damage", 0.25)) * 100)],
			"Không có trùm, không tính vượt ải. Giữ vàng, Tinh hoa và Mảnh thẻ đã nhặt."]:
		col.add_child(MobileKit.para("·  " + line, left_w - 80, 30))


## The phone Thử thách list on the left; returns the chosen row.
func _m_trials_left(root: Control, left_w: float) -> Button:
	var vp := get_viewport_rect().size
	var p := MobileKit.panel(root, Rect2(MobileKit.MARGIN, 124, left_w, vp.y - 124 - 36))
	var col := MobileKit.scroll_list(p, Rect2(20, 20, left_w - 28, p.size.y - 40), 12)
	col.add_child(MobileKit.para("Thắng nhận Tẩy Tủy Đan (đang có %d) để đặt lại cây kỹ năng." % _slot.pills, left_w - 80, 28, MobileKit.ORANGE))
	var chosen: Button = null
	for id in _challenges.ids():
		var c := _challenges.get_def(id)
		var open := _challenges.is_open(_slot, id)
		var on := id == _ch
		var wins := int(_slot.challenge_wins.get(id, 0))
		var b := MobileKit.button(Rect2(), MobileKit.box(MobileKit.PANEL_IN if open else MobileKit.NODE, MobileKit.GOLD if on else (MobileKit.RIM if open else MobileKit.CHIP_RIM), 6 if on else 4),
			MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 6), func() -> void:
				_ch = id
				_rebuild())
		b.custom_minimum_size = Vector2(0, 160 if open else 112)
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 20
		h.offset_right = -20
		h.add_theme_constant_override("separation", 16)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var ic := MobileKit.icon("pill" if open else "nav_lock", 56)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		# the PC strip's rule and facts (design-web mobile-gaps trials): name + status, the rule, "Ải 8 · 3 phút · …"
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(head)
		var nm := MobileKit.label(String(c.get("name", id)), 34, MobileKit.GOLD if open else MobileKit.OFF)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nm)
		var rule := String(c.get("desc", ""))
		if open:
			var st := MobileKit.label(("Đã thắng %d lần" % wins) if wins > 0 else "Chưa thắng", 26, Color("8fd08a") if wins > 0 else MobileKit.SOFT)
			st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(st)
		var line := MobileKit.label(rule if open else "Mở khi vượt Ải %d · %s" % [int(c.get("unlock", 0)), rule], 28 if open else 26, MobileKit.TEXT if open else MobileKit.OFF)
		line.clip_text = true
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.custom_minimum_size.x = 80
		v.add_child(line)
		if open:
			v.add_child(MobileKit.label(trial_meta(c, int(_challenges.data.get("pills_first", 2)), int(_challenges.data.get("pills", 1))), 26, MobileKit.SOFT))
		col.add_child(b)
		if on:
			chosen = b
	return chosen


## "Mở khi vượt Ải 12": why a mode is locked (the stage that opens it).
static func mode_lock_text(stage: int) -> String:
	return "Mở khi vượt Ải %d" % stage


## "Ải 8 · 3 phút · Tẩy Tủy Đan +2 / +1": a trial's base stage, length and pills (first win / again).
static func trial_meta(c: Dictionary, pills_first: int, pills: int) -> String:
	return "Ải %d · %d phút · Tẩy Tủy Đan +%d / +%d" % [int(c.get("base", 1)), int(c.get("duration", 300)) / 60, pills_first, pills]


## The phone detail panel on the right: heading, the mode chips, the mode's facts and "Vào trận".
func _m_detail(root: Control, det_w: float, unlocked: int, chosen: Button) -> void:
	var vp := get_viewport_rect().size
	var m := MobileKit.MARGIN
	var det := MobileKit.panel(root, Rect2(vp.x - m - det_w, 124, det_w, vp.y - 124 - 36))
	var iw := det_w - 56
	var h2 := HBoxContainer.new()
	h2.position = Vector2(28, 18)
	h2.add_theme_constant_override("separation", 20)
	det.add_child(h2)
	var first := not _slot.won(_n)
	var title := ("Trùm · " if _stages.is_boss(_n) else "") + "Ải %d" % _n
	var status := "Chưa mở" if _n > unlocked else ("Lần đầu: thêm đá" if first else "Đã qua")   # fits beside the title (2026-12-05)
	if _mode == "endless":
		var eb := _endless.base_stage(_slot.best, _stages)
		title = "Vô tận"
		status = "Ải %d · %s" % [eb, String(_stages.region(eb).get("name", ""))]
	elif _mode == "trials":
		var cd := _challenges.get_def(_ch)
		title = String(cd.get("name", _ch))
		status = "Dựa trên Ải %d" % int(cd.get("base", 1))
	h2.size = Vector2(iw, 64)
	h2.add_theme_constant_override("separation", 12)
	h2.add_child(MobileKit.label(title, 44 if _mode == "campaign" else 48, MobileKit.GOLD))   # the game font is wider than the web's
	var stl := MobileKit.label(status, 26, MobileKit.ORANGE)
	stl.size_flags_vertical = Control.SIZE_SHRINK_END
	h2.add_child(stl)
	if _mode == "campaign":   # the phone's Chi tiết page (design-web mobile-gaps detail; the PC sheet is D)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h2.add_child(sp)
		var more := MobileKit.action("Chi tiết", func() -> void: _m_stage_page(root), 56, 26)
		more.custom_minimum_size.x = 128
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h2.add_child(more)
	var col2 := VBoxContainer.new()
	col2.position = Vector2(28, 88)
	col2.size = Vector2(iw, 0)
	col2.add_theme_constant_override("separation", 6)
	det.add_child(col2)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 8)
	col2.add_child(modes)
	var opens := {"campaign": true, "endless": _endless.is_open(_slot), "trials": _challenges.mode_open(_slot)}
	var needs := {"campaign": 0, "endless": _endless.unlock(), "trials": _challenges.mode_unlock()}
	for md in [["campaign", "Thường"], ["endless", "Vô tận"], ["trials", "Thử thách"]]:
		var on: bool = _mode == md[0]
		var ok := bool(opens[md[0]])
		var sb := MobileKit.box(MobileKit.RIM if on else Color(0, 0, 0, 0), MobileKit.GOLD if on else MobileKit.CHIP_RIM, 3)
		var b := MobileKit.button(Rect2(), sb, MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 3), func() -> void:
			if ok:
				_mode = String(md[0])
				_rebuild()
			else:   # locked: say when it opens (it was a dead chip, audit 2026-12-08)
				Notice.note(String(md[1]), mode_lock_text(int(needs[md[0]])), null, true))
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = String(md[1])
		b.add_theme_font_size_override("font_size", 28)
		var fc := MobileKit.NODE if on else (MobileKit.TEXT if ok else MobileKit.OFF)   # locked modes grey (2026-12-05)
		for c in ["font_color", "font_disabled_color"]:
			b.add_theme_color_override(c, fc)
		for c in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(c, fc if on else MobileKit.GOLD)
		modes.add_child(b)
	var foes := HBoxContainer.new()
	foes.add_theme_constant_override("separation", 8)
	col2.add_child(foes)
	var st := _stages.load_stage(_n)
	var rows: Array = []
	var go_cb := _start
	var locked := _n > unlocked
	var time_s := -1
	if _mode == "campaign":
		var dur := int(st.get("duration", 300))
		var rw_first := _stages.rewards(_n, true)
		var rw_again := _stages.rewards(_n, false)
		time_s = dur
		rows = [["Thắng nhận", _m_icons([["coin", str(int(rw_first["gold"]))], ["gem", str(int(rw_first["gems"] if first else rw_again["gems"]))]])],
			["Độ khó", "máu x%s · đòn x%s · quái x%s" % [_dec(_stages.hp_mul(_n)), _dec(_stages.damage_mul(_n)), _dec(_stages.rate_mul(_n))]]]
	elif _mode == "endless":
		var eb := _endless.base_stage(_slot.best, _stages)
		st = _stages.load_stage(eb)
		rows = [["Kỷ lục", _mmss(_slot.endless_best) if _slot.endless_best > 0.0 else "Chưa có"],
			["Vòng mới mỗi", _mmss(float(st.get("duration", 300.0)))]]
		locked = false
		go_cb = func() -> void:
			Prefs.current().challenge_target = ""
			Prefs.current().endless_target = true
			Sfx.play("ui_start")
			get_tree().change_scene_to_file(RUN_SCENE)
	else:
		var cd := _challenges.get_def(_ch)
		st = _challenges.build(_ch)
		var cb := int(cd.get("base", 1))
		var cdur := int(st.get("duration", 180))
		var fw := int(_slot.challenge_wins.get(_ch, 0)) == 0
		time_s = cdur
		rows = [["Độ khó", "máu x%s · đòn x%s" % [_dec(_stages.hp_mul(cb) * float(st.get("hp_mul", 1.0))), _dec(_stages.damage_mul(cb))]],
			["Thắng nhận", _m_icons([["pill", str(int(_challenges.data.get("pills_first", 2)) if fw else int(_challenges.data.get("pills", 1)))],
				["coin", str(int(_stages.rewards(cb, false)["gold"]))]])]]
		locked = not _challenges.is_open(_slot, _ch)
		if locked:
			h2.get_child(1).text = "Mở khi vượt Ải %d" % int(cd.get("unlock", 0))
		go_cb = func() -> void:
			Prefs.current().challenge_target = _ch
			Prefs.current().endless_target = false
			Sfx.play("ui_start")
			get_tree().change_scene_to_file(RUN_SCENE)
	var mons := stage_monsters(st, _monsters)
	for id: String in mons.slice(0, 4 if time_s >= 0 else 6):
		var bx := _monster_box(id, true)
		bx.custom_minimum_size = Vector2(64, 64)
		foes.add_child(bx)
	if time_s >= 0:   # the time beside the monsters (web), not a row of its own
		var sp2 := Control.new()
		sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foes.add_child(sp2)
		var ck := MobileKit.icon("clock", 32)
		foes.add_child(ck)
		var tl := MobileKit.label("%02d:%02d" % [time_s / 60, time_s % 60], 32, MobileKit.GOLD)
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foes.add_child(tl)
	for row in rows:
		var rr := HBoxContainer.new()
		rr.custom_minimum_size = Vector2(0, 46)
		var k := MobileKit.label(String(row[0]), 26, MobileKit.SOFT)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rr.add_child(k)
		if row[1] is Control:
			rr.add_child(row[1])
		else:
			var vl := MobileKit.label(String(row[1]), 24 if String(row[0]) == "Độ khó" else 30, MobileKit.GOLD)   # one line in 520 px
			vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rr.add_child(vl)
		col2.add_child(rr)
		var rule := ColorRect.new()
		rule.color = MobileKit.CHIP_RIM
		rule.custom_minimum_size = Vector2(0, 2)
		col2.add_child(rule)
	if _mode != "endless" and not locked:
		col2.add_child(_m_deck_row(iw))
	var go := MobileKit.go_button(det, Rect2(24, det.size.y - 24 - 104, det_w - 48, 104), "Vào trận ▸", go_cb, 52)
	go.disabled = locked
	if not go.disabled:
		go.call_deferred("grab_focus")
	elif chosen != null:
		chosen.call_deferred("grab_focus")
	if _mode == "campaign" and OS.get_cmdline_user_args().has("--stage-detail"):   # shots: the phone Chi tiết page
		_m_stage_page.call_deferred(root)


## "2,67": a multiplier with two decimals and a Vietnamese comma (the PC page writes them the same way).
static func _dec(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


## Icon + number pairs in a row, e.g. the win rewards: [[icon, text], ...].
func _m_icons(pairs: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for pr: Array in pairs:
		h.add_child(MobileKit.icon(String(pr[0]), 32))
		var l := MobileKit.label(String(pr[1]), 30, MobileKit.GOLD)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.custom_minimum_size.x = l.get_minimum_size().x + 14
		h.add_child(l)
	return h


## The deck the run takes on a phone: ‹ name › and the deck's first skill icons, "+n" for the rest (PC: ◂ Bộ ▸ (Tab)).
func _m_deck_row(w: float) -> Control:
	var info := deck_info()
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(w, 68)
	h.add_theme_constant_override("separation", 8)
	if info.is_empty():
		return h
	for k in [-1, 1]:
		var b := MobileKit.action("", func() -> void: _cycle_deck(k), 60, 40)
		b.custom_minimum_size.x = 60
		var arr := Control.new()   # a drawn triangle: a glyph arrow sits off its cell (LESSONS 2026-12-08)
		arr.set_anchors_preset(Control.PRESET_FULL_RECT)
		arr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var flip: bool = int(k) > 0
		arr.draw.connect(func() -> void:
			var pts := MobileKit.back_arrow_points(arr.size * 0.6)
			var off := arr.size * 0.2
			var out := PackedVector2Array()
			for q in pts:
				var x := (arr.size.x * 0.6 - q.x) if flip else q.x
				out.append(Vector2(x, q.y) + off)
			arr.draw_colored_polygon(out, MobileKit.GOLD))
		b.add_child(arr)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		if k < 0:
			var nm := MobileKit.label(String(info["name"]), 30, MobileKit.GOLD)
			nm.custom_minimum_size.x = 96
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(nm)
	var ids: Array = info["skills"]
	var room := int((w - 2 * 60 - 96 - 4 * 8 - 50) / 44.0)
	for id: String in ids.slice(0, room):
		var t := TextureRect.new()
		t.texture = UiIcons.texture(id)
		t.custom_minimum_size = Vector2(36, 36)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
	if ids.size() > room:
		var more := MobileKit.label("+%d" % (ids.size() - room), 28, MobileKit.SOFT)
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(more)
	return h


## The phone's Chi tiết page (design-web mobile-gaps detail): the stage's monsters with scaled hp / damage on the
## left, its time marks and the events that can happen on the right; the back arrow closes it.
func _m_stage_page(root: Control) -> void:
	var vp := get_viewport_rect().size
	var under: Array = root.get_children()
	for c: Node in under:
		c.visible = false
	var page := ColorRect.new()
	page.color = MobileKit.BG
	page.size = vp
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(page)
	var title := "Chi tiết · %sẢi %d" % ["Trùm · " if _stages.is_boss(_n) else "", _n]
	MobileKit.top_bar(page, vp.x, title, func() -> void:
		for c: Node in under:
			c.visible = true
		page.queue_free(), [], Callable())
	MobileKit.overlay_back(page)   # Esc / Android back closes the page like its ◂
	var m := MobileKit.MARGIN
	var top := MobileKit.TOP_H + 28.0
	var lw := 700.0
	var st := _stages.load_stage(_n)
	var left := MobileKit.panel(page, Rect2(m, top, lw, vp.y - top - 36))
	var lv := VBoxContainer.new()
	lv.position = Vector2(28, 18)
	lv.size = Vector2(lw - 56, 0)
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)
	lv.add_child(MobileKit.label("Quái trong vùng · %s" % String(_stages.region(_n).get("name", "")), 34, MobileKit.GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	lv.add_child(grid)
	for mo: Dictionary in detail_monsters(st, _monsters, _stages.hp_mul(_n), _stages.damage_mul(_n)).slice(0, 8):
		var red: bool = mo["boss"] or mo["elite"]
		var c := Panel.new()
		c.custom_minimum_size = Vector2((lw - 56 - 10) / 2.0, 76)
		c.add_theme_stylebox_override("panel", MobileKit.box(MobileKit.NODE, Color("c8361e") if mo["boss"] else MobileKit.CHIP_RIM, 3))
		var pic := _monster_box(String(mo["id"]), true)
		pic.position = Vector2(10, 8)
		pic.size = Vector2(60, 60)
		pic.custom_minimum_size = Vector2(60, 60)
		c.add_child(pic)
		var nm := MobileKit.label(String(mo["name"]), 28, Color("ff8a8a") if red else MobileKit.TEXT)
		nm.position = Vector2(80, 4)
		nm.size = Vector2(c.custom_minimum_size.x - 90, 34)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(nm)
		var sl := MobileKit.label("♥%d · ⚔%d" % [roundi(mo["hp"]), roundi(mo["damage"])], 26, MobileKit.SOFT)
		sl.position = Vector2(80, 38)
		c.add_child(sl)
		grid.add_child(c)
	var ev_cfg: Dictionary = _run_cfg.get("events", {})
	var evs := detail_events(_stages.region(_n).get("events", []), _n, int(ev_cfg.get("min_stage", 0)), ev_cfg)
	if not evs.is_empty():
		lv.add_child(MobileKit.para("Sự kiện có thể gặp: " + ", ".join(evs), lw - 56, 26, Color("8ab8ff")))
	var rx := m + lw + 24
	var right := MobileKit.panel(page, Rect2(rx, top, vp.x - m - rx, vp.y - top - 36))
	right.add_child(MobileKit.label("Diễn biến", 34, MobileKit.GOLD))
	right.get_child(right.get_child_count() - 1).position = Vector2(28, 18)
	var list := MobileKit.scroll_list(right, Rect2(28, 66, right.size.x - 42, right.size.y - 84), 0)
	for mk: Array in detail_timeline(st, _monsters):
		var t := int(mk[0])
		var txt := String(mk[1]).replace("BOSS: ", "Trùm: ")
		var red := txt.begins_with("Trùm") or txt.contains("tinh anh")
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 50
		row.add_theme_constant_override("separation", 18)
		row.add_child(MobileKit.label("%02d:%02d" % [t / 60, t % 60], 28, MobileKit.SOFT))
		row.add_child(MobileKit.label(txt, 28, Color("ff8a8a") if red else MobileKit.TEXT))
		list.add_child(row)


## Every deck of the slot exists (missing ones start as the default) and the active one as {name, skills: [id]};
## {} without a slot. Shared by the PC deck switch and the phone deck row.
func deck_info() -> Dictionary:
	if _slot == null:
		return {}
	var cls0: Dictionary = GameData.load_json("res://assets/data/classes.json").get(_slot.cls, {})
	var ups: Array = GameData.load_json("res://assets/data/" + String(cls0.get("upgrades", ""))).get("upgrades", [])
	var dcfg: Dictionary = CardTree.load_default().data.get("deck", {})
	while _slot.decks.size() < int(dcfg.get("slots", 3)):
		_slot.decks.append({"name": "Bộ %d" % (_slot.decks.size() + 1),
			"cards": Deck.default_cards(ups, (cls0.get("start_skills", {}) as Dictionary).keys(), dcfg)})
	_slot.deck_active = clampi(_slot.deck_active, 0, _slot.decks.size() - 1)
	var d: Dictionary = _slot.decks[_slot.deck_active]
	var nm := String(d.get("name", "")).strip_edges()
	var skills := {}
	for u: Dictionary in ups:
		if String(u.get("kind", "")) == "skill":
			skills[String(u["id"])] = true
	var ids: Array = []
	for id: Variant in d.get("cards", []):
		if skills.has(String(id)):
			ids.append(String(id))
	return {"name": nm if nm != "" else "Bộ %d" % (_slot.deck_active + 1), "skills": ids}


## The shared settings page over the phone screen; closing it rebuilds the page.
func _mobile_settings(root: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	UiKit.dim(center)
	center.add_child(SettingsPanel.build_journal(func() -> void: center.queue_free()))
