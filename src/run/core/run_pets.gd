class_name RunPets
extends RefCounted
## Chim ưng's hawks, out of gd (plan 2026-12-03): each pet skill keeps count hawks circling over the hero; a
## cast sends each to its own monster (climb, stoop, impact) and back. Run keeps the dictionary (_pets).

var run: Node


func _init(p_run: Node) -> void:
	run = p_run


## Chim ưng (design/rogue-kits.md): every owned "pet" skill keeps its companion by the hero; a dive flies to its
## target at dive_speed, rakes it (the strike fx deals the damage) and flies back.
## The key of hawk [param k] of pet skill [param sid] in _pets (the first keeps the skill id).
static func pet_key(sid: String, k: int) -> String:
	return sid if k == 0 else "%s#%d" % [sid, k]


func step_pets(dt: float) -> void:
	var home: Vector2 = run.player_pos + run._hit_center
	for sid: String in run.pool.get("skills", {}):
		var ts: Dictionary = run.pool["skills"][sid]
		if String(ts.get("cast", "")) != "pet" or int(run.levels.get(sid, 0)) <= 0:
			continue
		for k in run._skill_count(sid, ts):
			step_pet(sid, ts, k, home, dt)


## One hawk (user 2026-12-03, "nhiều chim thì đậu ở đâu"): each extra cast is one more hawk; they all circle high
## above the head, evenly spaced.
func step_pet(sid: String, ts: Dictionary, k: int, home: Vector2, dt: float) -> void:
		var key := pet_key(sid, k)
		if not run._pets.has(key):
			run._pets[key] = {"pos": home + Vector2(0, -60), "state": "idle", "t": 0.0, "sprite": run._skill_sprite(sid, ts)}
		var pet: Dictionary = run._pets[key]
		pet["t"] = float(pet["t"]) + dt
		var t := float(pet["t"])
		# user 2026-12-03 (chose "bay lượn vòng trên cao"): no hawk sits on the hero; all of them circle high above
		# the head, evenly spaced round the ring
		var n: int = maxi(1, run._skill_count(sid, ts))
		var a := t * 1.2 + k * TAU / n
		var perch := home + Vector2(cos(a) * 34.0, -60.0 + sin(a) * 10.0)
		var speed := float(ts.get("dive_speed", 700.0)) * dt
		var pos: Vector2 = pet["pos"]
		match String(pet["state"]):
			"wait":   # the later hawks leave a beat after the first
				pet["delay"] = float(pet.get("delay", 0.0)) - dt
				pos = pos.lerp(perch, minf(1.0, dt * 8.0))
				if float(pet["delay"]) <= 0.0:
					pet["state"] = "climb"
			"climb":   # user 2026-12-03: it climbs high above the target first, then stoops diagonally
				var sky: Vector2 = pet["sky"]
				pos = pos.move_toward(sky, float(ts.get("climb_speed", 900.0)) * dt)
				if pos.distance_to(sky) <= 6.0:
					pet["state"] = "dive"
			"dive":
				var to: Vector2 = pet["target"]
				pos = pos.move_toward(to, speed)
				if pos.distance_to(to) <= 4.0:
					var fx: Dictionary = run._add_fx(String(pet["sprite"]), String(ts.get("anim", "strike")), float(pet["sc"]), float(pet["dmg"]), -1.0, to, sid, float(pet.get("kb", 140.0)))
					if not fx.is_empty():
						fx["effects"] = run.on_hit(sid)
					pet["state"] = "back"
			"back":
				pos = pos.move_toward(perch, speed)
				if pos.distance_to(perch) <= 10.0:
					pet["state"] = "idle"
			_:
				pos = pos.lerp(perch, minf(1.0, dt * 8.0))
		pet["face"] = signf((pos - (pet["pos"] as Vector2)).x) if absf((pos - (pet["pos"] as Vector2)).x) > 0.01 else float(pet.get("face", 1.0))
		pet["pos"] = pos


## Liên hoàn (design/rogue-kits.md): the stacks as pips in an arc over the hero, in the card level's colour
## (I steel .. V gold); a full stack glows white.
const COMBO_COLS := [Color("b8c4d8"), Color("6fb7e0"), Color("c38df5"), Color("e0364a"), Color("f2c14e")]


## Khiên chấn's charge as a thin shield-blue arc round the hero, from 12 o'clock, filling as damage is stored.
func draw_charge_rings() -> void:
	var k := 0
	for sid: String in run.pool.get("skills", {}):
		var f: float = run.charge_state(sid)
		if f <= 0.0:
			continue
		var c: Vector2 = run.player_pos + run._hit_center
		var r := 26.0 + k * 5.0
		run.draw_arc(c, r, 0.0, TAU, 40, Color(0.12, 0.18, 0.35, 0.35), 2.0)
		run.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * f, 40, Color(0.55, 0.75, 1.0, 0.55 + 0.45 * f), 2.5 if f < 1.0 else 3.5)
		k += 1


func draw_combo() -> void:
	if run.enemies == null or run.enemies.combo_per <= 0.0 or run.enemies.combo <= 0:
		return
	var col: Color = COMBO_COLS[clampi(int(run.levels.get("combo", 1)) - 1, 0, 4)]
	var full: bool = run.enemies.combo >= run.enemies.combo_max
	var top: Vector2 = run.player_pos + run._hit_center + Vector2(0, -44)
	for k in run.enemies.combo_max:
		var a: float = PI + PI * (float(k) + 0.5) / float(run.enemies.combo_max)
		var p := (top + Vector2(cos(a), sin(a) * 0.5) * 22.0).round()
		run.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.05, 0.03, 0.08, 0.8))
		if k < run.enemies.combo:
			run.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color.WHITE if full else col)


func draw_mark_reticle() -> void:
	if run._mark_sprite == "" or run.enemies == null or run.enemies.mark_uid < 0:
		return
	var i: int = run.enemies.index_of_uid(run.enemies.mark_uid)
	var sheet: SpriteSheet = run.sheets.get(run._mark_sprite)
	if i < 0 or sheet == null:
		return
	sheet.draw(run, "mark", run.clock, run.enemies.center_of(i), run._sprite_scale * float(sheet.meta.get("px_scale", 1.0)))


func draw_pets() -> void:
	for sid: String in run._pets:
		var pet: Dictionary = run._pets[sid]
		var sheet: SpriteSheet = run.sheets.get(String(pet["sprite"]))
		if sheet == null or not sheet.has_animation("fly"):
			continue
		var psc: float = run._sprite_scale * float(sheet.meta.get("px_scale", 1.0))
		if String(pet["state"]) == "climb":   # a shadow marks where it will land
			var tg: Vector2 = pet["target"]
			var k := clampf(1.0 - (pet["pos"] as Vector2).distance_to(pet["sky"]) / 260.0, 0.2, 1.0)
			run.draw_set_transform(tg + Vector2(0, 6), 0.0, Vector2(1.0, 0.45))
			run.draw_circle(Vector2.ZERO, 6.0 + 12.0 * k, Color(0, 0, 0, 0.35 * k))
			run.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if String(pet["state"]) == "dive" and sheet.has_animation("dive"):   # wings folded, a dart heading down
			var tg2: Vector2 = pet["target"]
			sheet.draw(run, "dive", float(pet["t"]), pet["pos"], psc, tg2.x < (pet["pos"] as Vector2).x)
			continue
		sheet.draw(run, "fly", float(pet["t"]), pet["pos"], psc, float(pet.get("face", 1.0)) < 0.0)
