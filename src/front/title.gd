extends Node2D
## The title screen, the game's first scene. Hướng C "Hoàng hôn trước trận" (design-web/games/bach-ai/specs/title.md,
## user 2026-11-26 chose it and approved the web set): a dusk sky, ridges of pass gates fading toward the horizon, one
## great gate on the near hill against the sun; the name over a soft dark wash; a horizontal text menu. The first item
## is the main action: "Tiếp tục" (the character played last) or "Chơi" when there is none; then "Chọn nhân vật",
## "Cài đặt", "Thoát".
##
## V3-V4 (plan 2026-12-03, user picked web "title-gate" option 2): the great gate is the Cổng ải stone gate of the game
## icon, the scene moves (clouds, birds, torch flicker, embers from the gate) and the name is hand-drawn pixel letters.
##
## Command line (after `--`), for shots: --force-slots (a preview character), --title-settings (open the settings).

const CHARACTERS_SCENE := "res://src/front/characters.tscn"
const LOBBY_SCENE := "res://src/lobby/lobby.tscn"
const CREDITS_SCENE := "res://src/front/credits.tscn"
const SKY := ["1a1030", "2e1640", "4a1c48", "7a2a44", "b0443a", "e0703a", "f2a04a"]
const RIDGES := ["8a3a48", "62283e", "421c32", "2a1224"]
const NIGHT := Color("140a14")
const P := 4.0   # one art pixel of the gate, clouds and birds = 4 screen px
## Hand-drawn letters of the name (5x7 caps, I 3 wide) and the Vietnamese marks drawn above them; "1" = stroke.
const GLYPH := {
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["111", "010", "010", "010", "010", "010", "111"],
}
const MARK := {"acute": ["00010", "00100"], "hook": ["01100", "00010", "00100"]}
const CLOUDS := [[80.0, 70.0, 46], [420.0, 120.0, 30], [760.0, 56.0, 38], [1100.0, 150.0, 26]]
const BIRDS := [[200.0, 160.0], [232.0, 176.0], [260.0, 150.0]]
const GATE := Vector2i(232, 80)   # the gate's art-pixel origin (screen 928, 320)

var _t := 0.0
var show_name := true:   # Credits (same scene behind the roll) hides the pixel name
	set(v):
		show_name = v
		if _fore:
			_fore.queue_redraw()
## The still front (near hill, dark wash, pixel name) is drawn once by this child, over the moving scene:
## redrawing its ~1,500 cells and 30 wash ovals every frame cost ~25 ms/frame (gamekit perf, 2026-12-05).
var _fore: Node2D
var _cv: CanvasItem = self   # the canvas the draw helpers paint on: self, or _fore in _draw_front
var _layer: CanvasLayer
var _menu: Control
var _name_cells: Array = []   # the pixel name, built once: [stroke cells, outline cells, drop cells]
var _embers: Array = []       # [x, y, age] in art pixels
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	if _fore == null:
		_fore = Node2D.new()
		_fore.draw.connect(_draw_front)
		add_child(_fore)
		get_viewport().size_changed.connect(_fore.queue_redraw)


func _ready() -> void:
	Sfx.music("menu")
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--gk-capture=")):
		_rng.seed = 1   # a capture (gamekit shot / ui-shots): the same embers every time, so ui-diff shows real changes
	var prefs := Prefs.current()
	if not prefs.is_fixed():
		prefs.ensure_slots()
	_build()
	if OS.get_cmdline_user_args().has("--title-settings"):
		_show_settings.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if _rng.randf() < 0.3 * delta * 60.0:   # embers out of the gate's mouth
		_embers.append([GATE.x + 28.0 + _rng.randf_range(-8.0, 8.0), GATE.y + 70.0, 0.0])
	for e: Array in _embers:
		e[2] += delta * 60.0
		e[1] -= 0.4 * delta * 60.0
		e[0] += sin(e[2] / 9.0) * 0.3 * delta * 60.0
	_embers = _embers.filter(func(e: Array) -> bool: return e[2] < 90.0)
	queue_redraw()


func _px(x: float, y: float, w: float, h: float, col: Color) -> void:
	_cv.draw_rect(Rect2(floorf(x) * P, floorf(y) * P, w * P, h * P), col)


func _ridge(row: int, x: float) -> float:
	return 330.0 + row * 46.0 + sin(x / (140.0 - row * 20.0) + row) * (14.0 + row * 6.0)


func _draw() -> void:
	var size := get_viewport_rect().size
	var ox := Prefs.current().menu_off   # a phone: the scene moved right; the sky and ridges fill the left too
	for i in SKY.size():   # the sky in bands
		draw_rect(Rect2(-ox, i * 52.0, size.x, 52.0), Color(SKY[i]))
	draw_rect(Rect2(-ox, SKY.size() * 52.0, size.x, size.y), Color(SKY[-1]))
	draw_circle(Vector2(1040, 300), 74.0, Color("ffd890"))
	draw_circle(Vector2(1040, 300), 56.0, Color("fff0c0"))
	for cl: Array in CLOUDS:   # flat pixel clouds drifting right, wrapping round
		var cx := floorf((fmod(cl[0] + _t * 12.0 * (60 - int(cl[2])), size.x + 300.0) - 150.0) / P)
		_px(cx, cl[1] / P, cl[2], 3, Color("c8607080"))
		_px(cx + 4, cl[1] / P - 2, cl[2] - 10, 2, Color("e0807880"))
	for row in RIDGES.size():   # far to near: the gates first, legs sunk deep, then the ridge over their feet
		var col := Color(RIDGES[row])
		for k in 9 - row:
			var gx := 120.0 + k * (150.0 + row * 40.0) + row * 37.0
			if gx > 820.0 and gx < 1240.0:   # the great gate stands there
				continue
			var gh := 16.0 + row * 10.0
			var gw := 10.0 + row * 5.0
			var gy := minf(_ridge(row, gx), _ridge(row, gx + gw * 3.0))
			draw_rect(Rect2(gx, gy - gh, gw, gh + 40.0), col)
			draw_rect(Rect2(gx + gw * 2.0, gy - gh, gw, gh + 40.0), col)
			draw_rect(Rect2(gx - 2.0, gy - gh - 5.0, gw * 3.0 + 4.0, 6.0), col)
		var pts := PackedVector2Array()
		var x := -ox
		while x <= size.x - ox:
			pts.append(Vector2(x, _ridge(row, x)))
			x += 8.0
		pts.append(Vector2(size.x - ox, size.y))
		pts.append(Vector2(-ox, size.y))
		draw_colored_polygon(pts, col)
	for bd: Array in (BIRDS if show_name else []):   # a few birds (not behind the credits roll) gliding across, wings flapping
		var bx := floorf(fmod(bd[0] + _t * 50.0, size.x + 100.0) / P)
		var by := floorf((bd[1] + sin(_t / 0.7 + bd[0]) * 6.0) / P)
		var up := int(_t / 0.25 + bd[0]) % 2
		_px(bx, by + up, 1, 1, Color("1a1020"))
		_px(bx + 1, by + 1, 1, 1, Color("1a1020"))
		_px(bx + 2, by + up, 1, 1, Color("1a1020"))
	_draw_gate()


## Drawn on `_fore` (once): the near hill, the oval wash behind the name and menu, the pixel name.
func _draw_front() -> void:
	_cv = _fore
	var ox := Prefs.current().menu_off
	var hill := PackedVector2Array()
	for k in 33:   # the near hill (a quadratic curve)
		var u := k / 32.0
		var p := Vector2(560, 720).lerp(Vector2(900, 560), u).lerp(Vector2(900, 560).lerp(Vector2(1280, 590), u), u)
		hill.append(p)
	hill.append(Vector2(1280, 590))   # a phone's wider frame: the hill runs on to the right edge
	hill.append(Vector2(get_viewport_rect().size.x - ox, 600))
	hill.append(Vector2(get_viewport_rect().size.x - ox, 720))
	hill.append(Vector2(1280, 720))
	_cv.draw_colored_polygon(hill, NIGHT)
	for k in 30:   # an oval wash behind the name and the menu, fading out smoothly
		var f := 1.0 - k / 30.0
		_ellipse(Vector2(300, 430), Vector2(500, 300) * f, Color(NIGHT, 0.032))
	if show_name:
		_draw_name(Vector2(60, 250), 6.0)
	_cv = self


## The Cổng ải gate of the game icon at 4x: stones, lintel, red seal keystone, flickering torches, the fire-lit mouth.
func _draw_gate() -> void:
	var X := float(GATE.x)
	var Y := float(GATE.y)
	_px(X, Y + 6, 56, 70, Color("4a4250"))
	var k := 0
	var y := Y + 12
	while y < Y + 76:
		_px(X, y, 56, 1, Color("2e2836"))
		var x := X + (4.0 if k % 2 else 10.0)
		while x < X + 56:
			_px(x, y, 1, minf(7.0, Y + 76 - y), Color("2e2836"))
			x += 14.0
		y += 7.0
		k += 1
	_px(X - 4, Y, 64, 7, Color("6a6074"))
	_px(X - 4, Y, 64, 1, Color("8e84a0"))
	_px(X + 24, Y - 5, 8, 9, Color("b3261e"))
	_px(X + 27, Y - 2, 2, 3, Color("f2c84a"))
	for r in 50:   # the arched mouth
		var half := roundf(sqrt(100.0 - pow(10.0 - r, 2)) * 1.4) if r < 10 else 14.0
		_px(X + 28 - half, Y + 26 + r, half * 2, 1, Color("0a0610"))
	var glow := 0.8 + 0.2 * sin(_t / 0.18)
	for ring: Array in [[16, Color("3a1a10")], [11, Color("8a3a18")], [6, Color("f0a040")]]:
		var rr := int(ring[0])
		for yy in range(-rr, 1):
			var half := roundf(sqrt(float(rr * rr - yy * yy)) * glow)
			_px(X + 28 - half, Y + 75 + yy, half * 2, 1, ring[1])
	for tx in [X + 8, X + 46]:   # torches flicker
		var f := int(_t / 0.12 + tx) % 3
		_px(tx, Y + 18, 2, 6, Color("3a2418"))
		_px(tx, Y + 14 - (1 if f == 1 else 0), 2, 4, Color("f0a040"))
		_px(tx, Y + 13 - f % 2, 1, 1, Color("fff1a0"))
	for e: Array in _embers:
		_px(e[0], e[1], 1, 1, Color("f0a040") if e[2] < 50.0 else Color("8a3a18"))


## "BÁCH ẢI" in hand-drawn pixel letters (V3): strokes two cells thick, a dark outline, a red drop under the strokes.
func _draw_name(at: Vector2, s: float) -> void:
	if _name_cells.is_empty():
		_name_cells = name_cells()
	for c: Vector2i in _name_cells[1]:
		_cv.draw_rect(Rect2(at + Vector2(c) * s, Vector2(s, s)), NIGHT)
	for c: Vector2i in _name_cells[2]:
		_cv.draw_rect(Rect2(at + Vector2(c) * s, Vector2(s, s)), Color("6a1a14"))
	var set := {}
	for c: Vector2i in _name_cells[0]:
		set[c] = true
	for c: Vector2i in _name_cells[0]:
		_cv.draw_rect(Rect2(at + Vector2(c) * s, Vector2(s, s)), Color("fff0d0") if set.has(c + Vector2i(0, -1)) else Color.WHITE)


## The name's cells: [strokes, outline, drop]; strokes are the glyph pixels doubled (2x2 each).
static func name_cells() -> Array:
	var word := [["B"], ["A", "acute"], ["C"], ["H"], [], ["A", "hook"], ["I"]]
	var base: Array[Vector2i] = []
	var x := 0
	for g: Array in word:
		if g.is_empty():
			x += 3
			continue
		var rows: Array = GLYPH[g[0]]
		for y in rows.size():
			for i in String(rows[y]).length():
				if String(rows[y])[i] == "1":
					base.append(Vector2i(x + i, y + 4))
		if g.size() > 1:
			var m: Array = MARK[g[1]]
			for y in m.size():
				for i in String(m[y]).length():
					if String(m[y])[i] == "1":
						base.append(Vector2i(x + i, y + (0 if g[1] == "hook" else 1)))
		x += String(rows[0]).length() + 1
	var strokes := {}
	for b: Vector2i in base:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			strokes[b * 2 + d] = true
	var outline := {}
	var drop := {}
	for c: Vector2i in strokes:
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 2), Vector2i(1, 2)]:
			if not strokes.has(c + d):
				outline[c + d] = true
		if not strokes.has(c + Vector2i(0, 1)):
			drop[c + Vector2i(0, 1)] = true
	return [strokes.keys(), outline.keys(), drop.keys()]


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 48:
		var ang := k * TAU / 48.0
		pts.append(c + Vector2(cos(ang) * r.x, sin(ang) * r.y))
	_cv.draw_colored_polygon(pts, col)


func _build() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	var root := Control.new()
	root.size = get_viewport_rect().size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_menu = Control.new()
	_menu.size = root.size
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_menu)
	var sub := UiKit.label("V Ư Ợ T   T R Ă M   Ả I", 24, Color("ffb070"))
	sub.position = Vector2(68, 404)   # under the pixel name (drawn in _draw_name)
	_menu.add_child(sub)

	var row := HBoxContainer.new()
	var phone := UiMode.mobile()   # a phone: bigger words and touch rows (specs/mobile.md: text >= 26, touch >= 96)
	row.add_theme_constant_override("separation", 28 if phone else 40)
	row.position = Vector2(72, 470 if phone else 500)
	_menu.add_child(row)
	var slot := Prefs.current().active_slot
	var items: Array = []
	if slot != null:
		items.append(["Tiếp tục", "Ải %d · %s" % [slot.best, _class_name(slot.cls)], func() -> void: get_tree().change_scene_to_file(LOBBY_SCENE)])
	else:
		items.append(["Chơi", "Tạo nhân vật đầu tiên", func() -> void: get_tree().change_scene_to_file(CHARACTERS_SCENE)])
	items.append(["Chọn nhân vật", "", func() -> void: get_tree().change_scene_to_file(CHARACTERS_SCENE)])
	items.append(["Cài đặt", "", func() -> void: _show_settings()])
	items.append(["Ghi công", "", func() -> void: get_tree().change_scene_to_file(CREDITS_SCENE)])
	if not phone:   # Android leaves with its own back / home button
		items.append(["Thoát", "", func() -> void: get_tree().quit()])
	var buttons: Array[Button] = []
	for it: Array in items:
		var b := _item(String(it[0]), String(it[1]), it[2])
		row.add_child(b)
		buttons.append(b)
	for k in buttons.size():   # ←/→ walk the menu in a ring
		buttons[k].focus_neighbor_right = buttons[(k + 1) % buttons.size()].get_path()
		buttons[k].focus_neighbor_left = buttons[(k + buttons.size() - 1) % buttons.size()].get_path()
	buttons[0].call_deferred("grab_focus")

	var version := UiKit.label("Phiên bản " + String(ProjectSettings.get_setting("application/config/version", "")), 26 if phone else 15, Color("a07868"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.position = Vector2(minf(root.size.x, 1280.0) - 330, root.size.y - (48 if phone else 34))
	version.size = Vector2(300, 30 if phone else 22)
	_menu.add_child(version)
	var hint := UiKit.label("← → chọn  ·  Enter xác nhận", 15, Color("a07868"))
	hint.position = Vector2(72, root.size.y - 34)
	_menu.add_child(hint)


const UNDERLINE := 4.0   # the focused word's ember underline (bottom border)


## Height of a title menu word: the phone gives it a 96 px touch row; the PC one is its 30 px text (Godot: 50 px).
static func item_height(phone: bool) -> float:
	return 96.0 if phone else 50.0


## Where the small second line ("Ải 3 · Kiếm sĩ") starts under a word: below the underline (user 2026-12-08).
static func sub_line_y(phone: bool) -> float:
	return item_height(phone) + UNDERLINE + 4.0


## A menu word (a flat text button: Godot sizes it from its text), muted; white with an ember underline when focused; a
## small second line under the main action.
func _item(title: String, line: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = Control.FOCUS_ALL
	var phone := UiMode.mobile()
	b.add_theme_font_size_override("font_size", 40 if phone else 30)
	if phone:
		b.custom_minimum_size = Vector2(0, item_height(true))
	var plain := StyleBoxEmpty.new()
	var on := StyleBoxFlat.new()
	on.bg_color = Color(0, 0, 0, 0)
	on.border_color = Color("ff7a3a")
	on.border_width_bottom = int(UNDERLINE)
	for st in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, plain)
	b.add_theme_stylebox_override("focus", on)
	b.add_theme_stylebox_override("hover", on)
	b.add_theme_color_override("font_color", Color("c8a890"))
	for k in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color("fff6e0"))
	b.pressed.connect(cb)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	if line != "":
		var l := UiKit.label(line, 26 if phone else 15, Color("e0b890"))
		l.position = Vector2(2, sub_line_y(phone))
		b.add_child(l)
	return b


func _class_name(cls: String) -> String:
	return String(GameData.load_json("res://assets/data/classes.json").get(cls, {}).get("name", cls))



func _show_settings() -> void:
	_menu.visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.get_child(0).add_child(center)
	UiKit.dim(center)
	center.add_child(SettingsPanel.build_journal(func() -> void:   # the web's settings spread (screen-settings-journal)
		center.queue_free()
		_menu.visible = true))


## Whether back (Esc / the Android gesture) quits: on a phone's title menu only, the root screen (it has no "Thoát";
## back no longer quits by itself, audit 2026-12-08).
static func back_quits(menu_visible: bool, mobile: bool) -> bool:
	return menu_visible and mobile


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and back_quits(_menu.visible, UiMode.mobile()):
		get_tree().quit()
		return
	if event.is_action_pressed("ui_cancel") and not _menu.visible:
		for c in _layer.get_child(0).get_children():
			if c is CenterContainer:
				c.queue_free()
		_menu.visible = true
