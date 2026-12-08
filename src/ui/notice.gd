class_name Notice
extends RefCounted
## Confirm slips and corner notes (design-web screen-notices-journal, approved 2026-11-28; user: "xóa, thêm, cập nhật cần
## phải hiện thông báo (có thể cho phép bỏ qua cho lần sau)").
## - [method ask]: a slip pinned over the book with "Thôi (Esc)" and the red action "(Enter)"; with a [param key] it
##   offers "Không hỏi lại (Space)", remembered in Prefs.skip_confirm (Cài đặt › Hỏi trước khi làm turns it back on).
## - [method note]: a short note at the bottom centre (over the book's lower edge and the key hint; the top right hid the back button and page headers, user 2026-11-30), gone after NOTE_S, at most NOTE_MAX, never takes the keys.
##
## Example:
##   Notice.ask("reset_tree", "Tẩy tuỷ cây kỹ năng?", "Bỏ hết các nút đã học.", "Tốn: 1 Tẩy Tủy Đan", "Tẩy tuỷ", do_reset)
##   Notice.note("Đã học Rèn thân · cấp 3", "−3 Tinh hoa · còn 21", UiIcons.texture("essence"))

const NOTE_S := 2.0
const NOTE_MAX := 2
const NOTE_BOTTOM := 712.0   # the notes' bottom edge (1280x720 view)
const OK_EDGE := Color("2a7a3a")

static var _notes: HBoxContainer


## Where the slips and notes go: the window's root (a note outlives a scene change); in a shot the screen sits in the
## capture's SubViewport instead, so they go there to be seen.
static func _host(tree: SceneTree) -> Node:
	if tree.current_scene != null:
		return tree.root
	for n in tree.root.get_children():
		if n is SubViewport:
			return n
	return tree.root


## A done action on the bottom row ([param warn]: a refusal, red edge).
static func note(title: String, sub := "", icon: Texture2D = null, warn := false, above := 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if warn:   # a refusal sounds like the disabled-button thud it replaces on phones (ButtonFeel)
		var audio := tree.root.get_node_or_null("Audio")
		if audio != null:
			audio.call("play_id", "ui_deny")
	if _notes == null or not is_instance_valid(_notes):
		var layer := CanvasLayer.new()
		layer.layer = 95
		_host(tree).add_child.call_deferred(layer)   # a screen may call it from _ready (parent busy)
		# one row of one-line notes side by side over the book's lower edge and the key hint: stacked notes
		# grew up over the page's stats and links (user 2026-11-30)
		_notes = HBoxContainer.new()
		_notes.add_theme_constant_override("separation", 8)
		_notes.resized.connect(func() -> void:
			var vs: Vector2 = _notes.get_viewport_rect().size if UiMode.mobile() else Vector2(1280, 720)
			_notes.position = Vector2(note_x(vs.x, _notes.size.x), note_bottom(vs.y, UiMode.mobile(), float(_notes.get_meta("above", 0.0))) - _notes.size.y))
		_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_notes)
	_notes.set_meta("above", above)   # a phone screen with a bottom tab bar lifts the notes over it
	if _notes.is_inside_tree():
		_notes.resized.emit()
	while _notes.get_child_count() >= NOTE_MAX:
		var old := _notes.get_child(0)
		_notes.remove_child(old)
		old.queue_free()
	var st := note_style(UiMode.mobile())
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Journal.PAPER
	sb.border_color = Journal.EDGE
	sb.set_border_width_all(3)
	sb.border_width_left = 8
	sb.border_color = Journal.EDGE
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 7
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := ColorRect.new()   # the coloured left edge (web .note border-left)
	edge.color = Journal.INK_RED if warn else OK_EDGE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	if icon != null:
		var ic := TextureRect.new()
		ic.texture = tight(icon)
		ic.custom_minimum_size = Vector2(st["icon"], st["icon"])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	var t := Journal.ink(title, int(st["title"]))   # one line: title, then the detail in soft ink
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	if sub != "":
		var s := Journal.ink(sub, int(st["sub"]), Journal.INK_SOFT)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
	_notes.add_child(p)
	p.draw.connect(func() -> void: p.draw_rect(Rect2(0, 0, 8, p.size.y), edge.color))
	var tw := p.create_tween()
	tw.tween_interval(NOTE_S)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_callback(p.queue_free)


## The note's ink and icon sizes: the PC's 18/15 px, the phone text sizes on a phone ([param mobile]).
static func note_style(mobile: bool) -> Dictionary:
	return {"title": 28, "sub": 24, "icon": 36} if mobile else {"title": 18, "sub": 15, "icon": 24}


## The notes' bottom edge on a screen [param vh] tall, [param above] px over the bottom bar a phone screen has (the
## lobby's tab bar: a note hid the tab names, audit 2026-12-08); else just above the bottom (NOTE_BOTTOM on 720).
static func note_bottom(vh: float, mobile: bool, above := 0.0) -> float:
	return vh - (720.0 - NOTE_BOTTOM) - (above if mobile else 0.0)


## The left edge that centres a note row [param w] wide on a screen [param vw] wide.
static func note_x(vw: float, w: float) -> float:
	return roundf((vw - w) * 0.5)


## [param icon] cut to its painted pixels: gear frames keep wide empty margins, so a 32 px box showed a small helmet.
static func tight(icon: Texture2D) -> Texture2D:
	var a := icon as AtlasTexture
	if a == null or a.atlas == null:
		return icon
	var img := a.atlas.get_image()
	if img == null:
		return icon
	var r := Rect2i(a.region)
	var used := img.get_region(r).get_used_rect()
	if used.size.x <= 0 or used.size == r.size:
		return icon
	var side := maxi(used.size.x, used.size.y)   # square, so KEEP_ASPECT scales both icons alike
	var c := used.get_center()
	var sq := Rect2i(c - Vector2i(side, side) / 2, Vector2i(side, side)).intersection(Rect2i(Vector2i.ZERO, r.size))
	var t := AtlasTexture.new()
	t.atlas = a.atlas
	t.region = Rect2(r.position + sq.position, sq.size)
	return t


## Asks before [param on_yes] (a delete or a reset). With [param key] != "" the slip offers "Không hỏi lại", and once
## the player ticked it, [param on_yes] runs at once next time.
static func ask(key: String, title: String, text: String, cost: String, yes: String, on_yes: Callable) -> void:
	var prefs := Prefs.current()
	if key != "" and prefs.skip_confirm.has(key):
		on_yes.call()
		return
	var tree := Engine.get_main_loop() as SceneTree
	var layer := CanvasLayer.new()
	layer.layer = 96
	_host(tree).add_child.call_deferred(layer)
	var slip := AskSlip.new()
	slip.setup(key, title, text, cost, yes, on_yes)
	layer.add_child(slip)


## True when [param key]'s confirm is skipped (tests, the settings row).
static func skipped(key: String) -> bool:
	return Prefs.current().skip_confirm.has(key)
