class_name RunHud
extends Control
## In-run HUD drawn from the run's state: xp bar across the top, level, clock,
## hp, kills and gold. Holds no state of its own.
##
## Example:
##   var hud := RunHud.new(); hud.run = run_node; canvas_layer.add_child(hud)

const XP_BAR := Color("4fa3e0")
const HP_BAR := Color("d9364a")
const BACK := Color(0.05, 0.05, 0.08, 0.85)
const TEXT := Color("f2ecd8")
const MUTED := Color("b9b2a0")
const SHADOW := Color(0, 0, 0, 0.7)

const TRAIL_HOLD := 0.5    # s the boss bar's recent-damage trail waits before catching up
const TRAIL_SPEED := 0.8   # bar widths a second it then shrinks
const EDGE_MARGIN := 26.0
const TOP_BAND := 92.0     # level badge, hp, clock, boss bar: arrows stay below
const BOTTOM_BAND := 60.0  # skill bar: arrows stay above
const POINT_MAX := 6       # elite arrows at most (the nearest)

var run: Node
var _gear: TextureButton
var _trail := 1.0          # boss bar trail (fraction of max hp)
var _trail_hold := 0.0
var _trail_boss := -1
var _seen_level := -1      # the level the badge last showed, to pop it on a level-up
var _pop_at := -10.0       # run clock of that level-up


func _ready() -> void:
	# a Control under a CanvasLayer has no parent rect: size it to the viewport
	# (anchors alone left it 0x0, so panels and the HUD were laid out at the corner)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_gear()
	_fit()
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	# a phone draws the whole HUD bigger: laid out on a smaller rect, then scaled up to the screen (run_config "mobile")
	var k := UiMode.hud_scale()
	scale = Vector2.ONE * k
	position = Vector2.ZERO
	size = get_viewport_rect().size / k
	if _gear != null:
		_gear.position = Vector2(gear_x(size.x), 20)


## The settings button (gear) at the right end of the HUD row: opens the pause menu.
func _make_gear() -> void:
	_gear = TextureButton.new()
	_gear.texture_normal = UiIcons.texture("gear")
	_gear.ignore_texture_size = true
	_gear.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_gear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gear.custom_minimum_size = Vector2(32, 32)
	_gear.size = Vector2(32, 32)
	Tip.attach(_gear, "Tạm dừng / Cài đặt", "Phím Esc.")
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.mouse_entered.connect(func() -> void: _gear.modulate = Color(1.25, 1.25, 1.25))
	_gear.mouse_exited.connect(func() -> void: _gear.modulate = Color.WHITE)
	_gear.pressed.connect(func() -> void: run.open_pause())
	add_child(_gear)


## Every HUD element sits on one row: icons centred on ROW, text baselines
## placed so the glyphs (digits, capitals) are centred on the same line.
const ROW := 44.0
const GLYPH_MID := 0.36   # baseline - this x font size = visual middle of digits/capitals


func _baseline(center_y: float, sz: int) -> float:
	return roundf(center_y + sz * GLYPH_MID)


func _draw() -> void:
	if run == null:
		return
	var font := ThemeDB.fallback_font
	var w := size.x
	_draw_hurt_edge()
	_draw_wave_call(font)
	# design-web screen-hud-hp-badge (B "Huy hiệu cấp", chosen 2026-11-29 "B đi"): a round level badge top-left with
	# the xp as a ring around it; beside it the name and a thick hp bar. Nothing across the top edge.
	_draw_level_badge(font, BADGE_C)
	var who := String(run.playing_slot.name) if run.get("playing_slot") != null else String(run.class_data.get("name", ""))
	var hb := Rect2(BADGE_C.x + BADGE_R + 14, HP_TOP, 240, 24)
	_ol(font, Vector2(hb.position.x, name_baseline(font)), who, NAME_SZ)
	var max_hp := float(run.stats["max_hp"])
	# low hp (under 30%): the bar's frame pulses red
	var low: bool = run.hp < max_hp * 0.3
	var edge := Color.BLACK.lerp(Color("ff3a4a"), 0.5 + 0.5 * sin(run.clock * 9.0)) if low else Color.BLACK
	draw_rect(hb.grow(2), edge)
	draw_rect(hb, Color("14101a"))
	# giáp ảo (user 2026-11-26): a grey part after the hp, shrinking as the buff runs out; when hp + it is over the
	# max the whole bar scales to that total so the grey part always shows (the usual shield bar)
	var wd: Array = run.ward_now()
	var grey := float(wd[0]) * float(wd[1])
	var hp_total := maxf(max_hp, run.hp + grey)
	var x0 := roundf(hb.size.x * clampf(run.hp / hp_total, 0.0, 1.0))
	# red fill in three bands (lit top, body, dark foot) and a pale gloss line, like the mockup's gradient
	draw_rect(Rect2(hb.position, Vector2(x0, hb.size.y)), Color("c0283a"))
	draw_rect(Rect2(hb.position, Vector2(x0, 7)), Color("e8475a"))
	draw_rect(Rect2(hb.position + Vector2(0, hb.size.y - 6), Vector2(x0, 6)), Color("9a1e2e"))
	draw_rect(Rect2(hb.position + Vector2(0, 2), Vector2(x0, 3)), Color(1, 1, 1, 0.25))
	if grey > 0.0:
		var gw := roundf(minf(hb.size.x - x0, hb.size.x * grey / hp_total))
		draw_rect(Rect2(hb.position + Vector2(x0, 0), Vector2(gw, hb.size.y)), Color("a8a8a8"))
		draw_rect(Rect2(hb.position + Vector2(x0, 0), Vector2(gw, 4)), Color("d0d0d0"))
	# the numbers centred in the bar from the font's own metrics (AGENTS.md: no hand-typed baselines); hp never
	# shows above the max (it was ceil'd while the max was rounded: "182 / 181")
	var shown_max := roundi(max_hp)
	_centered(font, Vector2(hb.get_center().x, _mid_baseline(font, hb.get_center().y, 16)), "%d / %d" % [mini(ceili(run.hp), shown_max), shown_max], 16)
	_draw_passive(Vector2(hb.end.x + 22, hb.get_center().y))
	_draw_buffs(font, Vector2(hb.position.x + 2, hb.end.y + 24))
	# middle: the clock on one line, "02:41 / 05:00 · Ải 11" (user 2026-11-26: horizontal, not stacked)
	var t := int(run.clock)
	var total := int(run.duration)
	var clock := "%02d:%02d" % [t / 60, t % 60]
	var tail := (" · Vòng %d" % (run.endless_cycle() + 1)) if run.endless else (" / %02d:%02d · Ải %d" % [total / 60, total % 60, run.stage_number])
	var cw := font.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var tw := font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var cx := roundf(w * 0.5 - (cw + tw) * 0.5)
	var cb := _mid_baseline(font, 36, 30)
	_ol(font, Vector2(cx, cb), clock, 30)
	_ol(font, Vector2(cx + cw, cb), tail, 18)
	# right: kills and gold (and Tinh hoa once there is some), icon + number pairs, left of the gear (touch pause)
	var pairs := [["skull", str(run.enemies.total_kills)], ["coin", str(run.gold)]]
	if run.pickups != null and run.pickups.essence > 0:
		pairs.append(["essence", str(run.pickups.essence)])
	var x := pairs_right(w)
	for k in range(pairs.size() - 1, -1, -1):
		var n := String(pairs[k][1])
		x -= font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_ol(font, Vector2(x, _mid_baseline(font, 36, 22)), n, 22)
		x -= 24
		UiIcons.draw(self, String(pairs[k][0]), Vector2(x + 8, 36), 2.0)
		x -= PAIR_GAP + 8.0
	_draw_skill_bar(font)
	_draw_pointers()
	_draw_boss_bar(font)


const PAIR_GAP := 6.0     # a number to the next icon on its left; the gear keeps it too (user 2026-12-08)


## Left edge of the settings gear (32 px) in a HUD [param w] wide.
static func gear_x(w: float) -> float:
	return w - 52.0


## Right edge of the last number of the kills / gold row: one pair step before the gear.
static func pairs_right(w: float) -> float:
	return gear_x(w) - PAIR_GAP


const BADGE_C := Vector2(46, 46)
const HP_TOP := 38.0       # the hp bar's top; the name sits above it with air (user 2026-11-30: the name touched it)
const NAME_SZ := 17
const LV_SZ := 24
const CAP_SZ := 10


## Baselines from the font's metrics (tests/unit/run/hud_layout_test.gd keeps the inked parts apart).
static func name_baseline(font: Font) -> float:
	return roundf(HP_TOP - 5.0 - font.get_descent(NAME_SZ))


static func level_baseline(font: Font, cy: float) -> float:
	return _mid_baseline(font, cy - 6.0, LV_SZ)


static func cap_baseline(font: Font, cy: float) -> float:
	return _mid_baseline(font, cy + 16.0, CAP_SZ)
const BADGE_R := 32.0
const POP_S := 0.42        # level-up pop length (web .badge.pop 420ms)


## The level badge (web .badge): a black rim, the xp ring filling clockwise from 12 o'clock, a dark disc with the
## level in gold over "CẤP". On a level-up it swells and glows for [constant POP_S].
func _draw_level_badge(font: Font, c: Vector2) -> void:
	if _seen_level != run.level:
		if _seen_level >= 0:
			_pop_at = run.clock
		_seen_level = run.level
	var k := clampf((run.clock - _pop_at) / POP_S, 0.0, 1.0)
	var pop := sin(k * PI) if k < 1.0 else 0.0   # 0 → 1 → 0
	var r := BADGE_R * (1.0 + 0.18 * pop)
	if pop > 0.0:
		draw_circle(c, r + 10.0, Color(1.0, 0.83, 0.42, 0.35 * pop))
	draw_circle(c, r + 3.0, Color.BLACK)
	draw_circle(c, r, Color("1a1626"))
	var frac := clampf(float(run.xp) / float(run.xp_needed()), 0.0, 1.0)
	if frac > 0.0:
		draw_arc(c, r - 3.5, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color("6aa6ff"), 7.0)
	draw_circle(c, r - 7.0, Color.BLACK)
	draw_circle(c, r - 9.0, Color("2c2440"))
	var lv := str(run.level)
	var sz := LV_SZ
	var lw := font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	_ol(font, Vector2(roundf(c.x - lw * 0.5), level_baseline(font, c.y)), lv, sz, Color("ffd36b"))
	var cap := "CẤP"
	var cw := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(roundf(c.x - cw * 0.5), cap_baseline(font, c.y)), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("c8c0d8"))


## A paper slip (web .slip): paper with an edge, a drop shadow and a red pin on top. Kept straight ([param tilt]
## 0): a tilted slip resampled its pixels and blurred the text (user 2026-11-26).
func _slip(r: Rect2, tilt: float) -> void:
	draw_set_transform(r.get_center(), tilt)
	var rr := Rect2(-r.size * 0.5, r.size)
	draw_rect(Rect2(rr.position + Vector2(0, 4), rr.size), Color(0, 0, 0, 0.4))
	draw_rect(rr, Journal.PAPER)
	draw_rect(rr, Journal.EDGE, false, 3.0)
	draw_circle(Vector2(0, rr.position.y), 7.0, Color("5a0c08"))
	draw_circle(Vector2(0, rr.position.y), 5.0, Journal.SEAL)
	draw_set_transform(Vector2.ZERO, 0.0)


## The baseline that puts a line of [param sz] text visually centred on [param center_y] (from the font's metrics).
static func _mid_baseline(font: Font, center_y: float, sz: int) -> float:
	return roundf(center_y + (font.get_ascent(sz) - font.get_descent(sz)) * 0.5)


## Light text with a black outline straight on the field (web hud-a .ol).
func _ol(font: Font, p: Vector2, s: String, sz: int, col := Color("f3e6c8")) -> void:
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color.BLACK)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _ink(font: Font, p: Vector2, s: String, sz: int, col: Color = Journal.INK) -> void:
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)



const SLOT := 40.0          # web hud-a .ski .sk: 40 px, black frame, dark slot, 32 px icon
const SLOT_GAP := 4.0
const SLOT_BOTTOM := 8.0   # gap under the bar
const ACTIVE := Color("ffd36b")


## Where an arrow for a target in direction [param dir] from [param from] meets the edge of [param area].
static func edge_point(from: Vector2, dir: Vector2, area: Rect2) -> Vector2:
	var t := INF
	if dir.x > 0.0001:
		t = minf(t, (area.end.x - from.x) / dir.x)
	elif dir.x < -0.0001:
		t = minf(t, (area.position.x - from.x) / dir.x)
	if dir.y > 0.0001:
		t = minf(t, (area.end.y - from.y) / dir.y)
	elif dir.y < -0.0001:
		t = minf(t, (area.position.y - from.y) / dir.y)
	return from if t == INF else from + dir * t


## One step of the boss bar's recent-damage trail: [trail, hold]. A drop starts a TRAIL_HOLD wait
## (hold > 0), then the trail shrinks at TRAIL_SPEED (hold < 0) until it meets the bar; a rising bar
## lifts it at once.
## The big bar of monster [param i]: (hp now, hp it spawned with). A late elite spawns above its kind's base hp
## (spawn_hp_mul); the bar against the base sat full until it was nearly dead (user 2026-11-30).
static func big_bar(enemies: Enemies, i: int) -> Vector2:
	return Vector2(enemies.hp[i], maxf(1.0, enemies.hp_cap[i]))


static func trail_step(trail: float, frac: float, hold: float, dt: float) -> Array:
	if frac >= trail:
		return [frac, 0.0]
	if hold == 0.0:
		return [trail, TRAIL_HOLD]
	if hold > 0.0:
		var h := hold - dt
		return [trail, h if h > 0.0 else -1.0]
	var t := maxf(frac, trail - TRAIL_SPEED * dt)
	return [t, 0.0 if t <= frac else -1.0]


## Arrows at the screen edge for the boss (red, bigger) and the nearest elites (gold) off screen;
## nearer targets draw bolder (after Warframe players' notes and Starship Survivors' edge arrows).
func _draw_pointers() -> void:
	var e = run.enemies
	if e == null:
		return
	var vp := hud_view(get_viewport_rect().size, Prefs.current().current_scale(), UiMode.hud_scale())
	var area := Rect2(EDGE_MARGIN, TOP_BAND, vp.x - EDGE_MARGIN * 2.0, vp.y - TOP_BAND - BOTTOM_BAND)
	var cam: Vector2 = run.camera_center()
	var half := vp * 0.5
	var elites := []
	for i in e.count:
		if e.state[i] == Enemies.DYING:
			continue
		var boss: bool = e.k_boss[e.kind[i]] == 1
		if not boss and e.k_elite[e.kind[i]] != 1:
			continue
		var d: Vector2 = e.pos[i] - cam
		if absf(d.x) < half.x and absf(d.y) < half.y:
			continue   # on screen
		if boss:
			_pointer(area, d, Color("ff4a5a"), 1.0, d.length(), true)
		else:
			elites.append([d.length(), d])
	if run.get("map_events") != null:   # Tế đàn / Xe hàng rong off screen: a red arrow
		for p: Vector2 in run.map_events.points():
			var dp: Vector2 = p - cam
			if absf(dp.x) >= half.x or absf(dp.y) >= half.y:
				_pointer(area, dp, Color("ff5a6a"), 0.9, dp.length(), false)
	elites.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(POINT_MAX, elites.size()):
		_pointer(area, elites[k][1], Color("f2c14e"), 0.75, elites[k][0], false)


func _pointer(area: Rect2, d: Vector2, col: Color, size: float, dist: float, boss: bool) -> void:
	var dir := d.normalized()
	var p := edge_point(area.get_center(), dir, area)
	var near := clampf(1.0 - (dist - 700.0) / 900.0, 0.35, 1.0)   # just off screen: bold; far: faint
	var s := (24.0 + 8.0 * near) * size   # long and narrow: a fat triangle reads as no direction at 1x
	var c := Color(col, 0.55 + 0.45 * near)
	var side := dir.orthogonal()
	var tip := p + dir * s * 0.55
	var back := p - dir * s * 0.45
	var notch := p - dir * s * 0.2   # a notched tail: an arrowhead, not a wedge
	var pts := PackedVector2Array([tip, back + side * s * 0.32, notch, back - side * s * 0.32])
	var out := PackedVector2Array([tip + dir * 2.5, back + side * (s * 0.32 + 2.5) - dir * 1.5, notch - dir * 2.0, back - side * (s * 0.32 + 2.5) - dir * 1.5])
	draw_colored_polygon(out, Color(0.05, 0.03, 0.05, c.a))
	draw_colored_polygon(pts, c)
	if boss:   # a skull behind the arrow names it
		UiIcons.draw(self, "skull", p - dir * s * 1.1, 2.0)


## The boss's name and hp under the clock while one is alive.
## The HUD's own view size: the viewport over the UI scale and the phone's [param hud] scale (the HUD node is drawn
## [param hud] times bigger, so its layout rect is that much smaller).
static func hud_view(viewport: Vector2, ui_scale: float, hud: float) -> Vector2:
	return viewport / maxf(0.01, ui_scale) / maxf(0.01, hud)


## A wave call across the upper screen while run.wave_call_t runs (fades in the last 0.5 s).
func _draw_wave_call(font: Font) -> void:
	if run.wave_call_t <= 0.0 or run.wave_call == "":
		return
	var a := clampf(run.wave_call_t / 0.5, 0.0, 1.0)
	var sz := 30
	var w := font.get_string_size(run.wave_call, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var vp := hud_view(get_viewport_rect().size, Prefs.current().current_scale(), UiMode.hud_scale())
	var p := Vector2(vp.x * 0.5 - w * 0.5, 150.0)
	draw_string_outline(font, p, run.wave_call, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 8, Color(0.08, 0.04, 0.04, a))
	draw_string(font, p, run.wave_call, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(1.0, 0.78, 0.35, a))


func _draw_boss_bar(font: Font) -> void:
	var i: int = run.enemies.boss_index()
	if i < 0:
		return
	var k: int = run.enemies.kind[i]
	# no paper and no backdrop (user 2026-12-05: "về như cũ", then "bỏ luôn" the dark backdrop): under the clock, the
	# name in light text, a red bar with a bright top edge and quarter marks; kept from later: x / y, phase, rage notch
	var w := 600.0
	var bar := Rect2(roundf(size.x * 0.5 - w * 0.5), 104, w, 24)   # tall enough for 16 px numbers
	var name := String(run.enemies.k_extra[k].get("name", run.enemies.kind_ids[k]))
	var phase := String(run.enemies.phase_name(i))   # phase 2 shows its own name (design/bosses.md)
	var enraged: bool = run.enemies.enraged(i)
	var tail := (" · " + phase if phase != "" else "") + (" · NỔI GIẬN" if enraged else "")
	var nw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var tw := font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var nx := roundf(size.x * 0.5 - (nw + tw) * 0.5)
	_text(font, Vector2(nx, bar.position.y - 10), name, 22)
	_text(font, Vector2(nx + nw, bar.position.y - 10), tail, 18, Color("ff6a5a") if enraged else Color("c8c0d8"))
	draw_rect(bar.grow(2), Color(0.05, 0.03, 0.05))   # opaque: the crowd must not show through the empty part
	var bb := big_bar(run.enemies, i)
	var frac := clampf(bb.x / maxf(1.0, bb.y), 0.0, 1.0)
	if i != _trail_boss:   # a new boss: the trail starts full (bosses spawn full; a shot's --boss-hp shows the trail)
		_trail_boss = i
		_trail = 1.0
		_trail_hold = 0.0
	var ts := trail_step(_trail, frac, _trail_hold, get_process_delta_time())
	_trail = ts[0]
	_trail_hold = ts[1]
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail, bar.size.y)), Color("f2d0c0"))   # recent damage
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("b0203a"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, 4)), Color("ff6a7a"))
	for f in [0.25, 0.75]:   # quarter marks; none at the middle, where the numbers sit
		draw_rect(Rect2(bar.position.x + bar.size.x * f - 1, bar.position.y, 2, bar.size.y), Color(0, 0, 0, 0.6))
	var ex: Dictionary = run.enemies.k_extra[k]
	if ex.has("rage_at"):   # where the boss turns enraged: a gold notch on the edges (the numbers stay clear)
		var rx := bar.position.x + bar.size.x * float(ex["rage_at"])
		draw_rect(Rect2(rx - 2, bar.position.y - 5, 4, 8), Color("f2c14e"))
		draw_rect(Rect2(rx - 2, bar.end.y - 3, 4, 8), Color("f2c14e"))
	var bmax := roundi(bb.y)
	_centered(font, Vector2(size.x * 0.5, _mid_baseline(font, bar.get_center().y, 16)), "%d / %d" % [mini(ceili(bb.x), bmax), bmax], 16)

## The class passive's icon after the hp bar: dim while it waits for its
## condition (Bất khuất: hp under 30%), bright with a frame while it is on.
func _draw_passive(c: Vector2) -> void:
	var pv: Dictionary = run.passive()
	if pv.is_empty():
		return
	var tex := UiIcons.texture(String(pv.get("id", "")))
	if tex == null:
		return
	var on: bool = run.passive_active() or not (pv.has("hp_below") or pv.has("still_s"))   # lit while it is on
	var r := Rect2((c - Vector2(13, 13)).round(), Vector2(26, 26))
	if on:
		var col := Color(String(run.class_data.get("color", "ffd36b")))
		draw_rect(r.grow(3), Color(col, 0.35 + 0.25 * sin(run.clock * 6.0)))
	draw_texture_rect(tex, r, false, Color.WHITE if on else Color(1, 1, 1, 0.4))


## Running buffs under the hp bar: the badge, a time bar under it, seconds
## left beside it.
func _draw_buffs(font: Font, at: Vector2) -> void:
	var x := at.x
	for id: String in run.buffs.active:
		var d: Dictionary = run.buff_def(id)
		var sh: SpriteSheet = run.sheets.get(String(d.get("sprite", "")))
		if sh == null:
			continue
		var c := Vector2(x + 14, at.y)
		sh.draw(self, "idle", 0.0, c, 1.5)
		var left := float(run.buffs.time_left(id))
		var total := maxf(0.01, float(d.get("duration", 8.0)))
		# time bar under the badge, in the badge's rim colour
		var bar := Rect2(c.x - 12, c.y + 16, 24, 3)
		draw_rect(bar, BACK)
		draw_rect(Rect2(bar.position, Vector2(roundf(24 * clampf(left / total, 0.0, 1.0)), 3)), Color(d.get("color", "f2ecd8")))
		_text(font, Vector2(c.x + 18, _baseline(c.y, 14)), "%d" % ceili(left), 14)
		x += 56


## Owned skills along the bottom centre: icon in a slot, a dark sweep for the
## cooldown left (clockwise from 12 o'clock), seconds left on longer cooldowns,
## gold frame while the skill is running (whirlwind spinning).
func _draw_skill_bar(font: Font) -> void:
	var skills: Array = run.skill_info()
	if skills.is_empty():
		return
	var w := skills.size() * SLOT + (skills.size() - 1) * SLOT_GAP
	var x := roundf(size.x * 0.5 - w * 0.5)
	var y := size.y - SLOT_BOTTOM - SLOT
	for si: Dictionary in skills:
		var r := Rect2(x, y, SLOT, SLOT)
		var cd: Array = run.cooldown_state(si["id"])
		draw_rect(r, Color(0.23, 0.14, 0.08, 0.8))
		var left := float(cd[0])
		var total := maxf(0.01, float(cd[1]))
		var k := clampf(left / total, 0.0, 1.0) if left > 0.0 else 0.0
		# the icon stays readable while it cools (user 2026-11-30: a dark fill over the paper-ink vector icons
		# left grey smudges): only dimmed, a clock sweep for the time left, the seconds small in the corner
		var tex: Texture2D = run.icon_texture(String(si["id"]))
		if tex != null:
			draw_texture_rect(tex, Rect2(r.position + Vector2(4, 4), Vector2(32, 32)), false, Color(1, 1, 1, 0.55) if k > 0.0 and run.charge_state(String(si["id"])) < 0.0 else Color.WHITE)
		var ch: float = run.charge_state(String(si["id"]))
		if ch >= 0.0:   # Khiên chấn (user 2026-12-03): no cooldown; the slot fills from the bottom as damage is stored
			var fh: float = (r.size.y - 4.0) * ch
			draw_rect(Rect2(r.position.x + 2, r.end.y - 2 - fh, r.size.x - 4, fh), Color(0.35, 0.6, 1.0, 0.35))
			var t := "%d%%" % roundi(ch * 100.0)
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var tp := Vector2(roundf(r.end.x - 3 - tw), _mid_baseline(font, r.end.y - 9, 12))
			draw_string_outline(font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, SHADOW)
			draw_string(font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
		elif k > 0.0:
			draw_colored_polygon(cooldown_sweep(r.get_center(), r.size.x * 0.5 - 2.0, k), Color(0, 0, 0, 0.45))
			if total >= 1.5:
				var t := UiKit.dec("%.1f", left) if left < 10.0 else str(ceili(left))
				var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				var tp := Vector2(roundf(r.end.x - 3 - tw), _mid_baseline(font, r.end.y - 9, 13))
				draw_string_outline(font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, SHADOW)
				draw_string(font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT)
		draw_rect(r.grow(-1), ACTIVE if bool(cd[2]) else Color.BLACK, false, 2.0)
		x += SLOT + SLOT_GAP


## The cooldown's dark wedge: from 12 o'clock clockwise over [param k] (0..1) of a turn, radius [param r].
static func cooldown_sweep(c: Vector2, r: float, k: float) -> PackedVector2Array:
	var pts := PackedVector2Array([c])
	var steps := maxi(2, ceili(32.0 * k))
	for i in steps + 1:
		var a := -PI * 0.5 + TAU * (1.0 - k) + TAU * k * float(i) / float(steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _centered(font: Font, baseline_center: Vector2, s: String, sz: int) -> void:
	var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := Vector2(roundf(baseline_center.x - sw * 0.5), baseline_center.y)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, SHADOW)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, TEXT)


func _text(font: Font, p: Vector2, s: String, sz: int, col := TEXT) -> void:
	draw_string(font, p + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, SHADOW)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


## F1 (plan 2026-12-03-player-feedback): when the hero is hit, a red band fades in from every screen edge, its
## strength the share of hp lost (run.hurt_edge), so a hit reads even inside a crowd.
func _draw_hurt_edge() -> void:
	var k := float(run.get("hurt_edge")) if run.get("hurt_edge") != null else 0.0
	if k <= 0.0:
		return
	var bands := 8
	var depth := 70.0
	for b in bands:
		var d := depth * float(b) / bands
		var col := Color(0.85, 0.05, 0.1, 0.55 * k * (1.0 - float(b) / bands))
		var s := depth / bands
		draw_rect(Rect2(d, d, size.x - 2.0 * d, s), col)
		draw_rect(Rect2(d, size.y - d - s, size.x - 2.0 * d, s), col)
		draw_rect(Rect2(d, d + s, s, size.y - 2.0 * d - 2.0 * s), col)
		draw_rect(Rect2(size.x - d - s, d + s, s, size.y - 2.0 * d - 2.0 * s), col)
