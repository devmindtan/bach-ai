extends Node2D
## Bách khoa (album) screen (design/ux/album.md, prototype design-web/screen-album.html, user approved
## 2026-11-23): tabs Quái / Boss / Kỹ năng (Q / E, LB / RB), a 7-column grid on the left, the chosen
## entry's details on the right. A monster or boss unlocks at its first kill (slot.bestiary); locked ones
## show as a dark silhouette with "?". Esc: lobby.
##
## Command line (after `--`), for shots: --album-tab=N (0 Quái, 1 Boss, 2 Kỹ năng), --album-sel=N,
## --album-cls=N (Kỹ năng: the class), --album-all (every monster unlocked).

const LOBBY_SCENE := "res://src/lobby/lobby.tscn"
const COLS := 5   # journal: the grid on the left page (design-web screen-album-journal)
const CELL := 84.0
const LEFT_PAGE := Rect2(110, 74, 470, 572)
const RIGHT_PAGE := Rect2(660, 74, 470, 572)
const WEAK := Color("ff6a78")
const RESIST := Color("a9a9b8")
const TABS := ["Quái", "Boss", "Kỹ năng"]

var _slot: Slot
var _monsters := {}
var _species := {}
var _where := {}          # monster id -> "Đồng cỏ, Rừng Âm U" (regions whose waves spawn it)
var _skills: Array = []   # [{id, name, element, cls, cooldown, desc}]
var _sheets := {}
var _tab := 0
var _sel := 0
var _all := false
var _right: VBoxContainer   # the right page column (ui_fit_test reads its width)
var _layer: CanvasLayer
var _cells: Array = []
var _cls := 0   # Kỹ năng: the class shown (Z / C)


func _ready() -> void:
	Sfx.music("menu")
	var prefs := Prefs.current()
	if prefs.is_fixed():
		prefs.ensure_preview_slot()
	else:
		prefs.ensure_slots()
	_slot = prefs.active_slot
	if _slot == null:
		get_tree().change_scene_to_file.call_deferred("res://src/front/characters.tscn")
		return
	_monsters = GameData.load_json("res://assets/data/monsters.json")
	_species = GameData.load_json("res://assets/data/species.json")
	_where = monster_regions(Stages.load_default())
	_skills = skill_entries()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--album-tab="):
			_tab = clampi(int(a.get_slice("=", 1)), 0, TABS.size() - 1)
		elif a.begins_with("--album-sel="):
			_sel = int(a.get_slice("=", 1))
		elif a.begins_with("--album-cls="):   # Kỹ năng: the class shown
			_cls = int(a.get_slice("=", 1))
		elif a == "--album-all":
			_all = true
	_build()


## True when this screen lays itself out over the whole phone width.
func full_width() -> bool:
	return UiMode.mobile()


func _draw() -> void:
	if full_width():
		return
	Journal.draw_desk(self, get_viewport_rect().size)
	Journal.draw_book(self, Journal.BOOK)


## Monster ids of the tab: plain monsters or bosses, in monsters.json order.
func entries(tab: int) -> Array:
	if tab == 2:
		return _skills
	var out := []
	for id: String in _monsters:
		var m = _monsters[id]
		if m is Dictionary and bool(m.get("boss", false)) == (tab == 1):
			out.append(id)
	return out


## True once monster [param id] has been killed (or every one with --album-all).
func unlocked(id: String) -> bool:
	return _all or int(_slot.bestiary.get(id, 0)) > 0


## Every class's skills for the Kỹ năng tab: {id, name, element, cls, cooldown, desc}.
static func skill_entries() -> Array:
	var out := []
	var classes := GameData.load_json("res://assets/data/classes.json")
	var elems: Dictionary = GameData.load_json("res://assets/data/species.json").get("elements", {})
	var dash_listed := false
	for cls: String in classes:   # every class (user 2026-11-26: the archer and assassin were missing)
		if cls.begins_with("_"):
			continue
		var pool := GameData.load_json("res://assets/data/" + String(classes[cls].get("upgrades", "upgrades_%s.json" % cls)))
		for u: Dictionary in pool.get("upgrades", []):
			if u.get("kind") != "skill" or (u.get("id") == "dash" and dash_listed):
				continue
			if u.get("id") == "dash":
				dash_listed = true
			var sp: Dictionary = pool.get("skills", {}).get(u["id"], {})
			out.append({"id": u["id"], "name": u.get("name", u["id"]), "element": String(elems.get(u.get("element", ""), "")),
				"cls": String(classes.get(cls, {}).get("name", cls)), "cooldown": float(sp.get("cooldown", 0.0)),
				"desc": String(u.get("desc", "")), "sp": sp, "max": int(u.get("max_level", 5)), "hero": FrontArt.hero_sprite(classes.get(cls, {}))})
	return out


## monster id -> the regions whose stage waves spawn it, by name ("Đồng cỏ, Rừng Âm U").
static func monster_regions(stages: Stages) -> Dictionary:
	var seen := {}
	for n in range(1, stages.count() + 1):
		var reg := String(stages.region(n).get("name", ""))
		for w: Dictionary in GameData.load_json(stages.waves_path(n)).get("waves", []):
			var id := String(w.get("monster", "")).get_slice("@", 0)
			if not seen.has(id):
				seen[id] = []
			if not (seen[id] as Array).has(reg):
				(seen[id] as Array).append(reg)
	var out := {}
	for id: String in seen:
		out[id] = ", ".join(seen[id])
	return out


func _unhandled_input(event: InputEvent) -> void:
	var n := shown().size()
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(LOBBY_SCENE)
		return
	var moved := true
	if event.is_action_pressed("ui_right"):
		_sel = mini(n - 1, _sel + 1)
	elif event.is_action_pressed("ui_left"):
		_sel = maxi(0, _sel - 1)
	elif event.is_action_pressed("ui_down"):
		_sel = mini(n - 1, _sel + COLS)
	elif event.is_action_pressed("ui_up"):
		_sel = maxi(0, _sel - COLS)
	elif _tab == 2 and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_Z, KEY_C]:
		var k := _class_names().size()   # Z / C: the previous / next class's skills
		_cls = posmod(_cls + (1 if event.physical_keycode == KEY_C else -1), maxi(1, k))
		_sel = 0
	elif _tab_key(event, 1):
		_tab = (_tab + 1) % TABS.size()
		_sel = 0
	elif _tab_key(event, -1):
		_tab = (_tab + TABS.size() - 1) % TABS.size()
		_sel = 0
	else:
		moved = false
	if moved:
		get_viewport().set_input_as_handled()
		_rebuild()


## Q / E on the keyboard, LB / RB on a gamepad switch tabs.
func _tab_key(event: InputEvent, dir: int) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return (event as InputEventKey).physical_keycode == (KEY_E if dir > 0 else KEY_Q)
	if event is InputEventJoypadButton and event.pressed:
		return (event as InputEventJoypadButton).button_index == (JOY_BUTTON_RIGHT_SHOULDER if dir > 0 else JOY_BUTTON_LEFT_SHOULDER)
	return false


func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_build()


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
	# left page (web screen-album-journal): "Bách khoa", the unlock count, the chapter line, class tabs (skills), the grid
	var title := Journal.ink("Bách khoa", 44)
	title.position = LEFT_PAGE.position + Vector2(0, -8)
	root.add_child(title)
	var opened := 0
	var total := 0
	for t in 2:
		for id: String in entries(t):
			total += 1
			opened += 1 if unlocked(id) else 0
	var count := Journal.ink("Đã mở %d/%d" % [opened, total], 20)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.custom_minimum_size = Vector2(200, 0)
	count.position = LEFT_PAGE.position + Vector2(LEFT_PAGE.size.x - 210, 8)
	root.add_child(count)
	var chap := Journal.ink("Chương: %s · %d mục" % [TABS[_tab], entries(_tab).size()], 20, Journal.INK_RED)
	chap.position = LEFT_PAGE.position + Vector2(0, 48)
	root.add_child(chap)
	var y := 80.0
	if _tab == 2:
		var tabs := HBoxContainer.new()
		tabs.position = LEFT_PAGE.position + Vector2(0, y)
		tabs.add_theme_constant_override("separation", 6)
		root.add_child(tabs)
		var names := _class_names()
		for i in names.size():
			var b := Button.new()
			b.text = names[i]
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 18)
			for st in ["normal", "hover", "pressed"]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = Journal.INK if i == _cls else Color(0, 0, 0, 0)
				sb.border_color = Journal.INK
				sb.set_border_width_all(2)
				sb.content_margin_left = 8
				sb.content_margin_right = 8
				b.add_theme_stylebox_override(st, sb)
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, Journal.PAPER if i == _cls else Journal.INK)
			b.pressed.connect(func() -> void:
				_cls = i
				_sel = 0
				_rebuild())
			tabs.add_child(b)
		y += 40.0
	var list := shown()
	_sel = clampi(_sel, 0, maxi(0, list.size() - 1))
	var scroll := ScrollContainer.new()   # more entries than the page holds scroll, the chosen one kept in view
	scroll.position = LEFT_PAGE.position + Vector2(0, y)
	scroll.size = Vector2(LEFT_PAGE.size.x + 14, LEFT_PAGE.size.y - y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var chosen: Control = null
	for i in list.size():
		var cell := _cell(list[i], i == _sel, i)
		grid.add_child(cell)
		if i == _sel:
			chosen = cell
	if chosen != null:
		(func() -> void: scroll.ensure_control_visible(chosen)).call_deferred()
	# the chapters are bookmark ribbons on the book's edge
	Journal.ribbons(root, TABS, [Color("3a6a8a"), Color("8a3a3a"), Color("6a8a3a")], _tab, _open_tab)
	var right := VBoxContainer.new()
	right.position = RIGHT_PAGE.position
	right.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
	right.add_theme_constant_override("separation", 2)
	root.add_child(right)
	_right = right
	if not list.is_empty():
		_detail(right, list[_sel])
	var foot := Journal.ink("←↑↓→ chọn · %s đổi dải%s · %s về sổ" % ["Q / E" if not UiKit.using_pad() else "LB / RB",
		" · Z / C đổi lớp" if _tab == 2 else "", "Esc" if not UiKit.using_pad() else "B"], 15, Journal.PAPER)
	foot.position = Vector2(Journal.BOOK.position.x, Journal.BOOK.end.y + 14)
	root.add_child(foot)


## The entries the grid shows: monsters / bosses, or the chosen class's skills (Lướt with the first class).
func shown() -> Array:
	if _tab != 2:
		return entries(_tab)
	var names := _class_names()
	var cname: String = names[clampi(_cls, 0, names.size() - 1)] if not names.is_empty() else ""
	return _skills.filter(func(e: Dictionary) -> bool: return String(e["cls"]) == cname or (String(e["id"]) == "dash" and _cls == 0))


func _class_names() -> Array:
	var out := []
	for e: Dictionary in _skills:
		if String(e["id"]) != "dash" and not out.has(String(e["cls"])):
			out.append(String(e["cls"]))
	return out


## Opens chapter [param i] (a ribbon press); the page rebuilds after the press.
func _open_tab(i: int) -> void:
	if i != _tab:
		_tab = i
		_sel = 0
		if is_inside_tree():
			_rebuild.call_deferred()


static func _left_click(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed \
		and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT


## A grid cell; a click selects it (index [param i]).
func _cell(e: Variant, on: bool, i := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(CELL, CELL)
	c.clip_contents = true   # a wide sprite (Dơi) must not spill into the next cell
	c.mouse_filter = Control.MOUSE_FILTER_STOP   # user 2026-11-23: the Album must work with the mouse
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if _left_click(ev) and i != _sel:
			_sel = i
			_rebuild.call_deferred())
	if _tab == 2:
		var ic := UiKit.card_icon(String(e["id"]), 56.0)
		if String(e.get("kind", "skill")) == "stat":
			ic.modulate = Journal.INK
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = Vector2(14, 14)
		c.add_child(ic)
	var id := "" if _tab == 2 else String(e)
	var lock := _tab < 2 and not unlocked(id)
	var boss := _tab == 1
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Journal.INK if on else Journal.SKETCH)   # a sketch cell on the page
		c.draw_rect(Rect2(Vector2(1.5, 1.5), c.size - Vector2(3, 3)), Journal.GOLD if on else (Journal.INK_RED if boss else Journal.INK), false, 3.0)
		if id != "":
			_draw_monster(c, id, c.size * 0.5, 36.0, lock)
		if lock:
			var f := ThemeDB.fallback_font
			c.draw_string(f, Vector2(0, c.size.y * 0.5 + 12), "?", HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 34, Journal.PAPER if on else Journal.DOTS))
	return c


## The monster's first frame, its body centred on [param at] with radius about [param r]; black when locked.
func _draw_monster(c: Control, id: String, at: Vector2, r: float, lock: bool) -> void:
	var m: Dictionary = _monsters[id]
	var sprite := String(m.get("sprite", id))
	if not _sheets.has(sprite):
		_sheets[sprite] = SpriteSheet.load_dir("res://assets/sprites/custom/" + sprite, sprite)
	var sheet: SpriteSheet = _sheets[sprite]
	if sheet == null:
		return
	# whole-number scale from the visible pixels of the first frame (frames carry empty margin: Yêu Tinh's is
	# wide), so every monster fills about the same box; centred on its visible rect, not the canvas
	var used := _used_rect(sheet)
	var k := maxf(1.0, floorf(r * 2.0 / maxf(1.0, maxf(used.size.x, used.size.y))))
	var mid := used.position + used.size * 0.5 - sheet.anchor
	var off := mid * k
	sheet.draw(c, sheet.animation_names()[0], 0.0, at - off, k, false, Color(0, 0, 0, 0.6) if lock else Color.WHITE)


var _used := {}


## The opaque pixels of [param sheet]'s first frame (cached by sprite name).
func _used_rect(sheet: SpriteSheet) -> Rect2:
	if _used.has(sheet.name):
		return _used[sheet.name]
	var r := Rect2(Vector2.ZERO, sheet.frame_size)
	if sheet.texture != null:
		var img := sheet.texture.get_image()
		img.decompress()
		var src := sheet.src_rect(sheet.frame_index(sheet.animation_names()[0], 0.0))
		var u := img.get_region(Rect2i(src)).get_used_rect()
		if u.size.x > 0:
			r = Rect2(u)
	_used[sheet.name] = r
	return r


## The right page: the entry in a 200 px sketch box, its name and line centred, weak / resist stamps, a ledger, notes.
func _detail(v: VBoxContainer, e: Variant) -> void:
	var art := Control.new()
	art.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 210)
	v.add_child(art)
	var box := Rect2((RIGHT_PAGE.size.x - 200) * 0.5, 0, 200, 200)
	var head := func(name: String, line: String) -> void:
		var h := Journal.ink(name, 44)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(h)
		if line != "":
			var l := Journal.ink(line, 20, Journal.INK_RED)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
	if _tab == 2:
		var sk: Dictionary = e
		art.draw.connect(func() -> void:
			art.draw_rect(box, Color("d8c498"))
			art.draw_rect(box, Journal.EDGE, false, 4.0))
		var ic := UiKit.card_icon(String(sk["id"]), 144.0)
		ic.position = box.position + Vector2(28, 28)
		art.add_child(ic)
		head.call(String(sk["name"]), "%s · Hệ %s" % [sk["cls"], sk["element"] if String(sk["element"]) != "" else "—"])
		v.add_child(Journal.ledger("", "Hồi chiêu", ("%.1f s" % float(sk["cooldown"])).replace(".", ",") if float(sk["cooldown"]) > 0.0 else "—", 20))
		v.add_child(Journal.ledger("", "Số cấp", str(int(sk.get("max", 5))), 20))
		var d := Journal.ink(String(sk["desc"]), 18)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
		v.add_child(d)
		return
	var id := String(e)
	var lock := not unlocked(id)
	var m: Dictionary = _monsters[id]
	art.draw.connect(func() -> void:
		art.draw_rect(box, Color("d8c498"))
		art.draw_rect(box, Journal.EDGE, false, 4.0)
		_draw_monster(art, id, box.get_center(), 80.0, lock))
	if lock:
		head.call("???", "Hạ một lần để ghi vào sổ")
		return
	var sp: Dictionary = _species.get("species", {}).get(String(m.get("species", "")), {})
	head.call(String(m.get("name", id)), String(sp.get("name", "—")) + (" · Trùm" if bool(m.get("boss", false)) else ""))
	var names: Dictionary = _species.get("elements", {})
	# weak (green) and resist (red) as ink stamps; they wrap onto a second line (user 2026-12-03: four stamps in one
	# row widened the page and pushed the ledger's numbers off it)
	var stamps := HFlowContainer.new()
	stamps.alignment = FlowContainer.ALIGNMENT_CENTER
	stamps.add_theme_constant_override("h_separation", 8)
	stamps.add_theme_constant_override("v_separation", 6)
	stamps.custom_minimum_size = Vector2(0, 40)
	v.add_child(stamps)
	var marks := []
	for x: String in sp.get("weak", []):
		marks.append(["Yếu " + String(names.get(x, x)), Color("2a7a3a")])
	for x: String in sp.get("resist", []):
		marks.append(["Kháng " + String(names.get(x, x)), Journal.INK_RED])
	if marks.is_empty():
		stamps.add_child(Journal.ink("Không yếu, không kháng hệ nào", 18, Journal.INK_SOFT))
	for mk: Array in marks:
		var st := Journal.ink(String(mk[0]), 18, mk[1])
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = mk[1]
		sb.set_border_width_all(3)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		st.add_theme_stylebox_override("normal", sb)
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		st.rotation = 0.0   # straight: a rotated label blurs (user 2026-11-26)
		stamps.add_child(st)
	# every number the monster has (user 2026-12-03: armour, run speed... were missing), two columns to fit the page
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 2)
	v.add_child(grid)
	for f: Array in monster_facts(m):
		var cell := Journal.ledger("", String(f[0]), String(f[1]), 19)
		cell.custom_minimum_size = Vector2((RIGHT_PAGE.size.x - 24) / 2.0, 0)
		var name_label: Label = cell.get_child(0).get_child(0)   # a long label shortens (…) instead of widening the page; no clip_text: it cut g / y / ệ (2026-12-05)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		grid.add_child(cell)
	var skills := monster_skills(m, _monsters)
	if skills != "":
		var sk := Journal.ink("Đặc tính: " + skills, 18)
		sk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sk.custom_minimum_size = Vector2(RIGHT_PAGE.size.x, 0)
		v.add_child(sk)
	v.add_child(Journal.ink("Đã hạ: %d · Gặp ở: %s" % [int(_slot.bestiary.get(id, 0)), _where.get(id, "—")], 18, Journal.INK_SOFT))


## How each behaviour fights, as the album names it (monsters.json behaviour).
const BEHAVIOURS := {"chase": "Đuổi theo", "swarm": "Bầy đàn", "charge": "Lao tới", "shoot": "Bắn xa", "zigzag": "Lượn chữ chi",
	"hop": "Nhảy vồ", "support": "Hỗ trợ", "flee": "Bỏ chạy", "boss_slime": "Nhảy dậm", "boss_tree": "Rễ cây"}


## The album's number rows of monster [param m] ([label, value]); armour is the shield's front guard.
static func monster_facts(m: Dictionary) -> Array:
	var guard: Dictionary = m.get("front_guard", {})
	var out := [["Máu (ải 1)", str(roundi(float(m.get("hp", 0))))], ["Sát thương", str(roundi(float(m.get("damage", 0))))],
		["Tốc độ chạy", str(roundi(float(m.get("speed", 0))))],
		["Giáp", ("−%d%% phía trước" % roundi((1.0 - float(guard.get("mul", 1.0))) * 100.0)) if not guard.is_empty() else "0"],
		["Kinh nghiệm", str(roundi(float(m.get("xp", 0))))], ["Cách đánh", String(BEHAVIOURS.get(String(m.get("behaviour", "")), "—"))]]
	if m.has("dash_speed"):
		out.append(["Tốc độ lao", str(roundi(float(m["dash_speed"])))])
	if m.has("bolt_damage"):
		out.append(["Sát thương đạn", str(roundi(float(m["bolt_damage"])))])
	if m.has("shoot_range"):
		out.append(["Tầm bắn", str(roundi(float(m["shoot_range"])))])
	return out


## What else monster [param m] does, one sentence ("" when nothing); [param all] names split children.
static func monster_skills(m: Dictionary, all: Dictionary) -> String:
	var out: Array[String] = []
	if m.has("explode"):
		out.append("nổ khi chết (%d sát thương)" % roundi(float(m["explode"].get("damage", 0))))
	if m.has("pool"):
		out.append("để lại vũng độc (%d sát thương)" % roundi(float(m["pool"].get("damage", 0))))
	if m.has("death_split"):
		var ds: Dictionary = m["death_split"]
		out.append("chết tách thành %d %s" % [int(ds.get("count", 2)), String(all.get(String(ds.get("into", "")), {}).get("name", "con nhỏ"))])
	if m.has("dodge"):
		out.append("né đòn khi bị áp sát")
	if m.has("heal_pct"):
		out.append("hồi %d%% máu cho quái quanh nó" % roundi(float(m["heal_pct"]) * 100.0))
	if m.has("front_guard"):
		out.append("khiên chặn đòn đánh từ phía trước")
	if m.has("gold_drop"):
		out.append("rơi %d vàng nếu hạ kịp trước khi nó trốn" % int(m["gold_drop"]))
	if m.has("summon"):
		out.append("gọi thêm quái")
	var s := ", ".join(out)
	return s.left(1).to_upper() + s.substr(1) + ("." if s != "" else "")


func _row(k: String, val: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var a := UiKit.label(k, 20, UiKit.MUTED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(UiKit.label(val, 20, UiKit.TEXT))
	return h


## The phone album ("Thanh đáy", user 2026-12-05 "hoàn thiện tất cả"): chapter chips (and class chips for skills) over
## big cells on the left, the entry (art, name, stamps, numbers, notes) scrolling on the right.
func _build_mobile(root: Control) -> void:
	var vp := get_viewport_rect().size
	var m := MobileKit.MARGIN
	MobileKit.background(root, vp)
	var opened := 0
	var total := 0
	for t in 2:
		for id: String in entries(t):
			total += 1
			opened += 1 if unlocked(id) else 0
	MobileKit.top_bar(root, vp.x, "Bách khoa", func() -> void: get_tree().change_scene_to_file(LOBBY_SCENE),
		[["nav_album", "Đã mở %d/%d" % [opened, total], "Mục đã mở"]], func() -> void: MobileKit.settings(root))
	var top := MobileKit.TOP_H + 20.0
	var rw := 600.0
	var lw := vp.x - 2 * m - 24 - rw
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(m, top)
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(tabs)
	for i in TABS.size():
		var c := MobileKit.chip(TABS[i], i == _tab, func() -> void:
			if i != _tab:
				_tab = i
				_sel = 0
				_rebuild(), 72, 28)
		c.custom_minimum_size.x = 150
		tabs.add_child(c)
	var y := top + 72 + 16
	var h := vp.y - y - 24
	var left := MobileKit.panel(root, Rect2(m, y, lw, h))
	var gy := 20.0
	if _tab == 2:
		var cls := HBoxContainer.new()
		cls.position = Vector2(20, 16)
		cls.add_theme_constant_override("separation", 8)
		left.add_child(cls)
		var names := _class_names()
		for i in names.size():
			var c := MobileKit.chip(String(names[i]), i == _cls, func() -> void:
				_cls = i
				_sel = 0
				_rebuild(), 64, 26)
			cls.add_child(c)
		gy = 96.0
	var list := shown()
	_sel = clampi(_sel, 0, maxi(0, list.size() - 1))
	var sc := ScrollContainer.new()
	sc.position = Vector2(20, gy)
	sc.size = Vector2(lw - 40, h - gy - 20)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	left.add_child(sc)
	var cs := 112.0
	var grid := GridContainer.new()
	grid.columns = maxi(1, int((lw - 40 - 22 + 12) / (cs + 12)))
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	var chosen: Control = null
	for i in list.size():
		var e: Variant = list[i]
		var on := i == _sel
		var id := "" if _tab == 2 else String(e)
		var lock := _tab < 2 and not unlocked(id)
		var c := MobileKit.button(Rect2(), MobileKit.box(MobileKit.PANEL_IN if on else MobileKit.NODE,
			MobileKit.GOLD if on else (Color("8a3a3a") if _tab == 1 else MobileKit.CHIP_RIM), 5 if on else 3),
			MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 5), func() -> void:
				if i != _sel:
					_sel = i
					_rebuild())
		c.custom_minimum_size = Vector2(cs, cs)
		c.clip_contents = true
		if _tab == 2:
			var ic := UiKit.card_icon(String(e["id"]), 72.0)
			ic.position = Vector2(20, 20)
			ic.size = Vector2(72, 72)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(ic)
		else:
			var art := Control.new()
			art.size = Vector2(cs, cs)
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			art.draw.connect(func() -> void:
				_draw_monster(art, id, art.size * 0.5, 44.0, lock)
				if lock:
					art.draw_string(ThemeDB.fallback_font, Vector2(0, cs * 0.5 + 14), "?", HORIZONTAL_ALIGNMENT_CENTER, cs, 40, MobileKit.SOFT))
			c.add_child(art)
		grid.add_child(c)
		if on:
			chosen = c
	if chosen != null:
		(func() -> void: sc.ensure_control_visible(chosen)).call_deferred()
	# the entry
	var right := MobileKit.panel(root, Rect2(vp.x - m - rw, top, rw, vp.y - top - 24))
	if list.is_empty():
		return
	var body := MobileKit.scroll_list(right, Rect2(24, 20, rw - 48, right.size.y - 40), 6)
	_m_entry(body, list[_sel], rw - 80)


## The phone album's entry column: art, name, line, weak / resist, numbers, notes.
func _m_entry(v: VBoxContainer, e: Variant, w: float) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	v.add_child(head)
	var art := Panel.new()
	art.custom_minimum_size = Vector2(160, 160)
	art.add_theme_stylebox_override("panel", MobileKit.box(MobileKit.NODE, MobileKit.CHIP_RIM, 3))
	head.add_child(art)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(hv)
	if _tab == 2:
		var sk: Dictionary = e
		var ic := UiKit.card_icon(String(sk["id"]), 112.0)
		ic.position = Vector2(24, 24)
		ic.size = Vector2(112, 112)
		art.add_child(ic)
		hv.add_child(MobileKit.label(String(sk["name"]), 40, MobileKit.GOLD))
		hv.add_child(MobileKit.label("%s · Hệ %s" % [sk["cls"], sk["element"] if String(sk["element"]) != "" else "—"], 28, MobileKit.ORANGE))
		v.add_child(MobileKit.row("", "Hồi chiêu", ("%.1f s" % float(sk["cooldown"])).replace(".", ",") if float(sk["cooldown"]) > 0.0 else "—", MobileKit.GOLD, 28))
		v.add_child(MobileKit.row("", "Số cấp", str(int(sk.get("max", 5))), MobileKit.GOLD, 28))
		v.add_child(MobileKit.para(String(sk["desc"]), w, 28))
		return
	var id := String(e)
	var lock := not unlocked(id)
	var m: Dictionary = _monsters[id]
	art.draw.connect(func() -> void: _draw_monster(art, id, art.size * 0.5, 64.0, lock))
	if lock:
		hv.add_child(MobileKit.label("???", 40, MobileKit.GOLD))
		hv.add_child(MobileKit.para("Hạ một lần để ghi vào sổ", w - 180, 28, MobileKit.ORANGE))
		return
	var sp: Dictionary = _species.get("species", {}).get(String(m.get("species", "")), {})
	hv.add_child(MobileKit.para(String(m.get("name", id)), w - 180, 40, MobileKit.GOLD))
	hv.add_child(MobileKit.label(String(sp.get("name", "—")) + (" · Trùm" if bool(m.get("boss", false)) else ""), 28, MobileKit.ORANGE))
	var names: Dictionary = _species.get("elements", {})
	var marks := PackedStringArray()
	for x: String in sp.get("weak", []):
		marks.append("Yếu " + String(names.get(x, x)))
	var res := PackedStringArray()
	for x: String in sp.get("resist", []):
		res.append("Kháng " + String(names.get(x, x)))
	if marks.is_empty() and res.is_empty():
		v.add_child(MobileKit.para("Không yếu, không kháng hệ nào", w, 26, MobileKit.SOFT))
	if not marks.is_empty():
		v.add_child(MobileKit.para(" · ".join(marks), w, 28, Color("8ad890")))
	if not res.is_empty():
		v.add_child(MobileKit.para(" · ".join(res), w, 28, Color("ff7a6a")))
	for f: Array in monster_facts(m):
		v.add_child(MobileKit.row("", String(f[0]), String(f[1]), MobileKit.GOLD, 28))
	var skills := monster_skills(m, _monsters)
	if skills != "":
		v.add_child(MobileKit.para("Đặc tính: " + skills, w, 26))
	v.add_child(MobileKit.para("Đã hạ: %d · Gặp ở: %s" % [int(_slot.bestiary.get(id, 0)), _where.get(id, "—")], w, 26, MobileKit.SOFT))
