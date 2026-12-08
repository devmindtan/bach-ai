class_name MapEvents
extends RefCounted
## Random map events (design-web run-shrine, user 2026-11-30: "cả 2 đều là sự kiện ngẫu nhiên xuất hiện trên bản đồ có
## thể cho bạn buff free, hoặc là 1 đánh đổi"): a Tế đàn (altar) or a Xe hàng rong (trader's cart) appears on the
## field for a while, carrying one offer from run_config "map_events" (a free buff, or a trade of hp or run gold).
## Stand by it and press E: its panel opens and the run pauses (the shop, or the altar's offer). Like ChallengeEvents it reaches the run's
## helpers by name.
##
## Example:
##   map_events.run = self; map_events.step(dt); map_events.draw()

var run   # the Run node
var cfg: Dictionary = {}
var active: Array = []        # [{kind, pos, offer, life, hold, used}]
var _next := -1.0
var _rng := RandomNumberGenerator.new()
var _held := false   # E was down last step (a tap opens the shop once)
var touch: Variant = null   # phone opening (walk onto it); null: UiMode.mobile(); tests set true / false
var _forced := {}   # shots: --map-event=altar@5[:offer_id] puts that event by the hero at 5 s


func setup(p_run, p_cfg: Dictionary, seed_value: int) -> void:
	run = p_run
	cfg = p_cfg
	_rng.seed = seed_value + 917
	_next = float(cfg.get("first_after", 30.0))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map-event="):
			var v := a.get_slice("=", 1)
			_forced = {"kind": v.get_slice("@", 0), "t": float(v.get_slice("@", 1).get_slice(":", 0)),
				"offer": v.get_slice(":", 1) if v.contains(":") else ""}


## Spawns on its timer, ages the events, and fills the hold while the hero stands by one with the key down.
func step(dt: float) -> void:
	if cfg.is_empty() or run.stage_number < int(cfg.get("min_stage", 1)):
		return
	if not _forced.is_empty() and run.clock >= float(_forced["t"]):
		_spawn(String(_forced["kind"]), String(_forced["offer"]), 70.0)
		_forced = {}
		if OS.get_cmdline_user_args().has("--shop-open"):   # shots: the event's panel
			run.open_event(active[-1])
	if run.clock >= _next:   # a chance roll every check_every s (user 2026-11-30: "tỉ lệ chỉ có 5% thôi")
		_next = run.clock + float(cfg.get("check_every", 30.0))
		if active.size() < int(cfg.get("max_on_field", 1)) and _rng.randf() < float(cfg.get("chance", 0.05)):
			_spawn()
	var hold_key := Input.is_physical_key_pressed(KEY_E) or Input.is_action_pressed("ui_accept")
	var i := 0
	while i < active.size():
		var e: Dictionary = active[i]
		e["life"] = float(e["life"]) - dt
		if float(e["life"]) <= 0.0:
			active.remove_at(i)
			continue
		var near := (e["pos"] as Vector2).distance_to(run.player_pos + run._hit_center) <= float(cfg.get("radius", 46.0))
		# a tap of E by an event opens its panel and the run pauses (user 2026-11-30: "khi mở bảng tương tác phải
		# dừng trận đấu lại"): the trader's shop, or the altar's offer to take or leave
		# a phone has no E: walking onto the event opens it, once until the hero leaves (audit 2026-12-08)
		if not bool(e["used"]) and should_open(near, hold_key and not _held, bool(e.get("armed", true)), UiMode.mobile() if touch == null else bool(touch)):
			e["armed"] = false
			run.open_event(e)
		elif not near:
			e["armed"] = true
		i += 1
	_held = hold_key


## Whether an event opens now: on a [param mobile] phone when the hero is [param near] and it is [param armed] (the
## hero left it since it last opened); elsewhere on a fresh press of E ([param key_edge]) by it.
static func should_open(near: bool, key_edge: bool, armed: bool, mobile: bool) -> bool:
	if not near:
		return false
	return armed if mobile else key_edge


## The last line over an event: how to open it on this device.
static func prompt(mobile: bool, shop: bool) -> String:
	if mobile:
		return "Đi vào để xem hàng" if shop else "Đi vào để xem"
	return "Bấm E để xem hàng" if shop else "Bấm E để xem"


func is_shop(e: Dictionary) -> bool:
	return cfg.get("kinds", {}).get(String(e["kind"]), {}).has("wares")


func _spawn(kind := "", offer_id := "", dist := -1.0) -> void:
	var kinds: Dictionary = cfg.get("kinds", {})
	if kinds.is_empty():
		return
	if not kinds.has(kind):
		kind = String(kinds.keys()[_rng.randi() % kinds.size()])
	var offers: Array = kinds[kind].get("offers", kinds[kind].get("wares", []))
	if offers.is_empty():
		return
	var ring: Array = cfg.get("ring", [240.0, 360.0])
	var r := dist if dist > 0.0 else _rng.randf_range(float(ring[0]), float(ring[1]))
	var p: Vector2 = run.player_pos + Vector2.from_angle(_rng.randf() * TAU) * r
	var lim: float = run._arena_half - 60.0
	p = p.clamp(Vector2(-lim, -lim), Vector2(lim, lim))
	var offer: Dictionary = offers[_rng.randi() % offers.size()]
	for o: Dictionary in offers:
		if String(o.get("id", "")) == offer_id:
			offer = o
	var wares: Array = []   # the trader's shelf: shop_size wares drawn at random, each sold once
	if kinds[kind].has("wares"):
		var pool: Array = (kinds[kind]["wares"] as Array).duplicate()
		for k in mini(int(cfg.get("shop_size", 4)), pool.size()):
			wares.append((pool.pop_at(_rng.randi() % pool.size()) as Dictionary).duplicate())
	active.append({"kind": kind, "pos": p, "offer": offer, "wares": wares,
		"life": float(cfg.get("life", 40.0)), "hold": 0.0, "used": false})
	run.wave_call = String(kinds[kind].get("call", "Có sự kiện trên bản đồ!"))
	run.wave_call_t = 2.5


## True when the hero can pay [param offer] (gold in hand for a gold trade; any hp for an hp trade).
func can_take(offer: Dictionary) -> bool:
	if offer.has("cost_gold") and int(run.gold) < int(offer["cost_gold"]):
		return false
	return true


## Pays the offer's cost and gives its reward: a buff for some seconds, levels to a random owned skill, Đổi
## charges, or healing.
func take(e: Dictionary) -> void:
	apply(e["offer"])
	e["used"] = true
	e["life"] = minf(float(e["life"]), 2.0)   # it fades soon after


## User 2026-12-03 ("khi trao đổi xong với thương nhân thì nó phải mất chứ"): when the run resumes, a trader's
## cart that sold at least one ware is used up and fades within 2 s, like the altar after its offer; a cart left
## without a purchase stays for another visit.
func close_shops() -> void:
	for e: Dictionary in active:
		if bool(e["used"]) or not is_shop(e):
			continue
		for w: Dictionary in e.get("wares", []):
			if bool(w.get("sold", false)):
				e["used"] = true
				e["life"] = minf(float(e["life"]), 2.0)
				break


## Pays an offer / ware and gives its rewards (shared by the altar and the trader's shop).
func apply(o: Dictionary) -> void:
	if o.has("cost_gold"):
		run.gold -= int(o["cost_gold"])
	if o.has("cost_hp"):   # a share of the current hp, never below 1
		run.hp = maxf(1.0, float(run.hp) * (1.0 - float(o["cost_hp"])))
	if o.has("buff"):
		run.buffs.activate(String(o["buff"]), float(o.get("time", 20.0)))
		run._recompute_stats()
	if o.has("skill_levels"):
		var owned: Array = []
		for sid: String in run.levels:
			var u: Dictionary = run.upgrade(sid)
			if String(u.get("kind", "")) == "skill" and int(run.levels[sid]) > 0 and int(run.levels[sid]) < int(u.get("max_level", 5)):
				owned.append(sid)
		if not owned.is_empty():
			var sid := String(owned[_rng.randi() % owned.size()])
			run.levels[sid] = mini(int(run.upgrade(sid).get("max_level", 5)), int(run.levels[sid]) + int(o["skill_levels"]))
			run._recompute_stats()
			run.wave_call = "%s lên cấp %d!" % [String(run.upgrade(sid).get("name", sid)), int(run.levels[sid])]
			run.wave_call_t = 2.5
	if o.has("rerolls"):
		run.rerolls += int(o["rerolls"])
	if o.has("heal"):
		run.hp = minf(float(run.stats["max_hp"]), float(run.hp) + float(run.stats["max_hp"]) * float(o["heal"]))
	if o.has("skill_levels_all"):
		for sid: String in run.levels:
			var u: Dictionary = run.upgrade(sid)
			if String(u.get("kind", "")) == "skill" and int(run.levels[sid]) > 0:
				run.levels[sid] = mini(int(u.get("max_level", 5)), int(run.levels[sid]) + int(o["skill_levels_all"]))
		run._recompute_stats()
	if o.has("gold"):
		run.gold += int(o["gold"])
	if o.has("chest"):
		run._drop_chest(run.player_pos + Vector2(28, 0))
	Sfx.play(deal_sound(o))


## The sound of a deal: paid in gold it is a purchase like every shop in the game ("buy"); a gift or an altar
## deal opens like a chest (sound audit 2026-12-08).
static func deal_sound(o: Dictionary) -> String:
	return "buy" if int(o.get("cost_gold", 0)) > 0 else "chest"


var _prompts: Array = []   # boxes queued by draw() for draw_prompts()


## The events on the field: the sprite ("spent" once used); the offer slip by the hero is queued for draw_prompts().
func draw() -> void:
	for e: Dictionary in active:
		var kd: Dictionary = cfg.get("kinds", {}).get(String(e["kind"]), {})
		var sh: SpriteSheet = run.sheets.get(String(kd.get("sprite", "")))
		var p: Vector2 = e["pos"]
		if sh != null:
			var anim := "spent" if bool(e["used"]) and sh.has_animation("spent") else "idle"
			var a := 1.0 if float(e["life"]) > 3.0 or int(float(e["life"]) * 8.0) % 2 == 0 else 0.35
			sh.draw(run, anim, run.clock, p, run._sprite_scale * float(sh.meta.get("px_scale", 1.0)) * float(kd.get("scale", 1.5)), false, Color(1, 1, 1, a))
		if bool(e["used"]):
			continue
		var near := p.distance_to(run.player_pos + run._hit_center) <= float(cfg.get("radius", 46.0)) * 2.2
		if not near:
			continue
		var o: Dictionary = e["offer"]
		var lines := [String(kd.get("name", "")), String(o.get("text", ""))]
		var ok := can_take(o)
		lines.append(prompt(UiMode.mobile(), false) if ok else "Không đủ vàng (%d / %d)" % [int(run.gold), int(o.get("cost_gold", 0))])
		if is_shop(e):
			lines = [String(kd.get("name", "")), "%d món hàng · bạn có %d vàng" % [(e["wares"] as Array).size(), int(run.gold)], prompt(UiMode.mobile(), true)]
			ok = true
		_prompts.append({"p": p, "lines": lines, "ok": ok, "color": kd.get("color", "#c9a65a"), "head": kd.get("color", "#ffd36b")})


## The prompt boxes queued by [method draw], drawn after the hero so it never covers them.
func draw_prompts() -> void:
	if not shows_prompts(run.state == run.State.PLAYING):
		_prompts.clear()
		return
	var font := ThemeDB.fallback_font
	for q: Dictionary in _prompts:
		var lines: Array = q["lines"]
		var w := 0.0
		for k in lines.size():
			w = maxf(w, font.get_string_size(lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 15 if k > 0 else 17).x)
		var pad := 14.0
		var box := prompt_rect(q["p"], Vector2(w + pad * 2.0, 22.0 + 3 * 21.0 + 6.0))
		run.draw_rect(box, Color(0.13, 0.11, 0.18, 0.94))
		run.draw_rect(box, Color(q["color"]), false, 2.0)
		for k in lines.size():
			var col := Color(q["head"]) if k == 0 else (Color("f2ecd8") if k == 1 else (Color("b9b2a0") if q["ok"] else Color("ff7a6a")))
			run.draw_string(font, box.position + Vector2(pad, 26 + k * 21), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if k == 0 else 15, col)
	_prompts.clear()


## Whether the slips show: not behind an open shop, altar, level-up or pause panel.
static func shows_prompts(playing: bool) -> bool:
	return playing


## The prompt box of an object whose feet are at [param feet]: centred under them, clear of the centre-top wave
## call and of the trader beside the cart (phone audit 2026-12-08; at its side it hid the trader).
static func prompt_rect(feet: Vector2, size: Vector2) -> Rect2:
	return Rect2((feet + Vector2(-size.x * 0.5, 18.0)).round(), size)


## Where the events are (for the HUD's edge arrows).
func points() -> Array:
	var out := []
	for e: Dictionary in active:
		if not bool(e["used"]):
			out.append(e["pos"])
	return out
