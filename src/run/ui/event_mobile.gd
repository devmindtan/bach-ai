class_name EventMobile
extends RefCounted
## The map events' panels on a phone (design-web mobile-gaps shop / altar, Android plan 2026-12-08): the trader's
## wares as four big cards (icon, the ware's text, a price button; the ones the gold cannot pay for dimmed) with
## Rời đi under them, and the altar's one offer in big text with Bỏ qua / Nhận. Text >= 28 px, buttons >= 88 px.

const M := 48.0
const CHEST_SPRITE := "chest"


## The icon a ware or offer shows: its buff, else what it gives.
static func icon_of(o: Dictionary) -> String:
	if o.has("buff"):
		return String(o["buff"])
	for k: String in ["chest", "heal", "gold", "rerolls", "skill_levels", "skill_levels_all"]:
		if o.has(k):
			return {"chest": "chest", "heal": "heart", "gold": "coin", "rerolls": "star", "skill_levels": "star",
				"skill_levels_all": "star"}[k]
	return "star"


## The ware's picture: the first frame of its buff's / chest's map sprite (items.json), else a UI icon.
static func ware_icon(o: Dictionary, px: int) -> Control:
	var sprite := ""
	if o.has("buff"):
		var bd: Dictionary = GameData.load_json("res://assets/data/items.json").get("buffs", {}).get(String(o["buff"]), {})
		if bd.has("icon"):   # a buff drawn by an icon, not a map sprite (Giáp đá: item_low_hp)
			return MobileKit.icon(String(bd["icon"]), px)
		sprite = String(bd.get("sprite", ""))
	elif o.has("chest"):
		sprite = CHEST_SPRITE
	var dir := "res://assets/sprites/custom/%s" % sprite
	if sprite != "" and ResourceLoader.exists("%s/%s_strip.png" % [dir, sprite]):
		var sh := SpriteSheet.load_dir(dir, sprite)
		var at := AtlasTexture.new()
		at.atlas = sh.texture
		at.region = sh.src_rect(0)
		var t := TextureRect.new()
		t.texture = at
		t.custom_minimum_size = Vector2(px, px)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t
	return MobileKit.icon("shield" if o.has("buff") else icon_of(o), px)   # a buff without a map sprite (Giáp đá)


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
	var t := MobileKit.label(title, 56, MobileKit.GOLD)
	t.position = Vector2(M, 14)
	root.add_child(t)
	return root


static func _plain(r: Rect2, text: String, cb: Callable, font := 40) -> Button:
	var b := MobileKit.button(r, MobileKit.box(MobileKit.PANEL, MobileKit.RIM, 4), MobileKit.box(MobileKit.PANEL_IN, MobileKit.GOLD, 6), cb)
	b.text = text
	b.add_theme_font_size_override("font_size", font)
	return b


## The trader's shop; [param p] is RunPanels, [param e] the event (its wares carry "sold" once bought).
static func show_shop(p: Control, e: Dictionary) -> Control:
	var run: Node = p.run
	var me = run.map_events
	var root := _frame(p, "Thương nhân lang thang")
	var vp: Vector2 = root.size
	var sub := HBoxContainer.new()
	sub.position = Vector2(M, 84)
	sub.add_theme_constant_override("separation", 10)
	root.add_child(sub)
	sub.add_child(MobileKit.label("Trả bằng vàng nhặt trong trận · bạn có", 30, MobileKit.SOFT))
	sub.add_child(MobileKit.icon("coin", 28))
	sub.add_child(MobileKit.label(str(int(run.gold)), 30, MobileKit.GOLD))
	var wares: Array = e.get("wares", [])
	var cw := (vp.x - 2 * M - 20) / 2.0
	var ch := 180.0
	var first: Button = null
	var tapped := false
	for i in wares.size():
		var w: Dictionary = wares[i]
		var pos := Vector2(M + (i % 2) * (cw + 20), 136 + (i / 2) * (ch + 20))
		var pan := MobileKit.panel(root, Rect2(pos, Vector2(cw, ch)))
		var sold := bool(w.get("sold", false))
		var ok: bool = not sold and me.can_take(w)
		if not ok:   # dimmed, still opaque: the map's signs must not show through (first try used modulate)
			var dim := ColorRect.new()
			dim.color = Color(0.1, 0.07, 0.12, 0.6)
			dim.position = Vector2(4, 4)
			dim.size = Vector2(cw - 8, ch - 8)
			dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pan.add_child.call_deferred(dim)
		var ic := ware_icon(w, 72)
		ic.position = Vector2(28, (ch - 72) / 2.0)
		ic.size = Vector2(72, 72)
		pan.add_child(ic)
		var t := MobileKit.label(String(w.get("text", "")), 34)
		t.position = Vector2(124, 16)
		t.size = Vector2(cw - 124 - 230, ch - 32)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pan.add_child(t)
		var price := int(w.get("cost_gold", 0))
		var tag := "Đã mua" if sold else ("Miễn phí" if price == 0 else "%d vàng" % price)
		var b := _plain(Rect2(Vector2(cw - 28 - 200, (ch - 88) / 2.0), Vector2(200, 88)), tag, func() -> void:
			if not ok:   # a touch on a dimmed ware says why instead of doing nothing
				Notice.note("Đã mua" if sold else "Thiếu vàng", "" if sold else "Cần %d vàng" % price, null, true)
				return
			me.apply(w)
			w["sold"] = true
			show_shop(p, e), 32)
		pan.add_child(b)
		pan.mouse_filter = Control.MOUSE_FILTER_PASS
		if first == null and ok:
			first = b
		if not ok and not tapped and "--shop-short-tap" in OS.get_cmdline_user_args():   # shots: a touch on a ware too dear
			tapped = true
			b.pressed.emit.call_deferred()
	var leave := _plain(Rect2(Vector2(vp.x - M - 420, vp.y - 24 - 104), Vector2(420, 104)), "Rời đi", func() -> void: run.resume())
	root.add_child(leave)
	(first if first != null else leave).call_deferred("grab_focus")
	return root


## The altar's one offer: the text big, what the hp becomes when it costs hp; Bỏ qua / Nhận.
static func show_altar(p: Control, e: Dictionary) -> Control:
	var run: Node = p.run
	var me = run.map_events
	var o: Dictionary = e["offer"]
	var root := _frame(p, "")
	var vp: Vector2 = root.size
	var r := Rect2(Vector2((vp.x - 900) / 2.0, 110), Vector2(900, 350))
	var pan := MobileKit.panel(root, r)
	pan.add_theme_stylebox_override("panel", MobileKit.box(MobileKit.PANEL, Color("ff5a6a"), 4))
	var v := VBoxContainer.new()
	v.position = Vector2(40, 28)
	v.size = Vector2(r.size.x - 80, r.size.y - 56)
	v.add_theme_constant_override("separation", 14)
	pan.add_child(v)
	var t := MobileKit.label("Tế đàn", 60, Color("ff8a8a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var txt := MobileKit.label(String(o.get("text", "")), 40)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size.x = v.size.x
	v.add_child(txt)
	var ok: bool = me.can_take(o)
	if float(o.get("cost_hp", 0.0)) > 0.0:
		var hp := int(run.hp)
		var after := hp - int(round(hp * float(o["cost_hp"])))
		var l := MobileKit.label("Máu: %d → %d" % [hp, after], 30, MobileKit.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if not ok:
		var short := MobileKit.label("Không đủ vàng (%d / %d)" % [int(run.gold), int(o.get("cost_gold", 0))], 30, Color("ff7a6a"))
		short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(short)
	var by := r.end.y + 40
	var leave := _plain(Rect2(Vector2(r.position.x, by), Vector2(430, 112)), "Bỏ qua", func() -> void: run.resume(), 44)
	root.add_child(leave)
	var take := MobileKit.go_button(root, Rect2(Vector2(r.end.x - 430, by), Vector2(430, 112)), "Nhận ▸", func() -> void:
		me.take(e)
		run.resume(), 48)
	take.disabled = not ok
	(take if ok else leave).call_deferred("grab_focus")
	return root
