extends "res://src/front/title.gd"
## The Credits screen (plan V8, user 2026-12-04: "Cuộn trước cổng", design-web screen-credits-roll): the title's dusk
## scene and gate without the name or menu, the credits rolling up in a clipped column left of the gate. Text from
## assets/data/credits.json (credits_test: every licence file in assets/credits is named there). ↑ ↓ scroll, Esc back.

const TITLE_SCENE := "res://src/front/title.tscn"
const CLIP := Rect2(70, 70, 640, 560)   # the roll never leaves this box: the key hint below it stays clear
const SPEED := 28.0                     # px / s
const FAST := 240.0
const FADE := 56.0   # lines fade out over this many px at the box's top and bottom edge: never cut in half

var _roll: VBoxContainer
var _y := 0.0
var _holder: Control = null   # phone: holds ◂, kept at the view's left edge whatever the menu offset


func _ready() -> void:
	show_name = false
	Sfx.music("menu")
	var layer := CanvasLayer.new()
	add_child(layer)
	var clip := Control.new()
	clip.position = CLIP.position
	clip.size = CLIP.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(clip)
	_roll = VBoxContainer.new()
	_roll.size = Vector2(CLIP.size.x, 0)
	_roll.add_theme_constant_override("separation", 2)
	clip.add_child(_roll)
	for s: Dictionary in GameData.load_json("res://assets/data/credits.json").get("sections", []):
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 22)
		_roll.add_child(gap)
		_roll.add_child(_line(String(s["title"]).to_upper(), 28, Color("ffb070")))
		for l: String in s["lines"]:
			_roll.add_child(_line(l, 22, Color("f3e6c8")))
	var keys := UiKit.label("tự cuộn · ↑ ↓ cuộn nhanh · Esc về tiêu đề", 18, Color("c8a878"))
	keys.position = Vector2(70, 680)
	layer.add_child(keys)
	if UiMode.mobile():   # a phone has no Esc (plan 2026-12-05 A5): ◂ at the view's left edge, past the menu offset
		_holder = Control.new()
		_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_holder)
		MobileKit.back_button(_holder, Vector2(MobileKit.MARGIN, 16),
			func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))


func _line(t: String, size: int, col: Color) -> Label:
	var l := UiKit.label(t, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(CLIP.size.x, 0)
	l.add_theme_color_override("font_shadow_color", Color(0.08, 0.04, 0.08, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _process(delta: float) -> void:
	super(delta)
	var v := SPEED
	if Input.is_action_pressed("ui_down"):
		v = FAST
	elif Input.is_action_pressed("ui_up"):
		v = -FAST
	_y += v * delta
	var h := _roll.get_combined_minimum_size().y
	if _y > h:              # the last line left the top: start again from the bottom of the box
		_y = -CLIP.size.y
	elif _y < -CLIP.size.y:
		_y = h
	_roll.position.y = -_y
	if _holder != null:
		_holder.position.x = -GameSettings.menu_off
	for l: Control in _roll.get_children():
		var top := l.position.y - _y
		var edge := minf(top, CLIP.size.y - (top + l.size.y))
		l.modulate.a = clampf(edge / FADE, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(TITLE_SCENE)
