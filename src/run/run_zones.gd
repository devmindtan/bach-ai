class_name RunZones
extends RefCounted
## What skills leave on the field, out of gd (plan 2026-12-03): burn / poison / smoke / pull / pulse / rain
## zones, spawned where an effect lands, stepped every tick and drawn under the monsters. Run keeps the list (zones).

var run: Node


func _init(p_run: Node) -> void:
	run = p_run


# --- lasting zones (user 2026-11-18): what a skill leaves on the field -------------

## A zone where an effect lands: its centre, radius and start come from the
## effect sprite's own hitbox (no typed numbers), zd from the skill's "zone":
## burn: every "tick" s puts "burn" on monsters inside for "time" s (scorch drawn);
## pull: drags monsters inside toward the centre at "strength" px/s while the
## effect's damaging frames play (bosses are not moved).
func spawn_zone(zd: Dictionary, sheet: SpriteSheet, anim: String, sc: float, at: Vector2, src: String, dmg: float) -> void:
	var hb := SpriteHitbox.of(sheet, anim, at, sc)
	if hb == null:
		return
	var a := sheet.animation(anim)
	var act: Array = a.get("hitbox", {}).get("active", [0, 0])
	var start := SpriteHitbox.frame_time(a, int(act[0]))
	var hits := SpriteHitbox.frame_time(a, int(act[1]) + 1) - start
	var kind := String(zd.get("kind", "burn"))
	var z := {"kind": kind, "pos": hb.center, "r": hb.radius * float(zd.get("radius_mul", 1.0)),
		"wait": start, "t": float(zd.get("time", hits)), "life": float(zd.get("time", hits)),
		"tick": 0.0, "src": src, "dmg": dmg, "zd": zd}
	if kind == "smoke":   # Bom khói (user 2026-12-02): starts small and spreads out to full size over "spread" s
		z["r_max"] = z["r"]
		z["r0"] = float(z["r"]) * float(zd.get("grow_from", 0.35))
		z["r"] = z["r0"]
	if kind == "pulse":   # Bão sét (user 2026-11-22): pulses = the tier's bolt columns, evenly over the zone's time
		var pl: Array = zd.get("pulses", [2])
		var n: int = maxi(1, int(pl[clampi(int(run.levels.get(src, 1)) - 1, 0, pl.size() - 1)]))
		z["every"] = float(z["life"]) / n
		z["tick"] = float(z["every"]) * 0.5   # mid-slot: the last pulse lands before the zone ends
		z["sheet"] = sheet
		z["sc"] = sc
		z["at"] = at
	run.zones.append(z)


func step_zones(dt: float) -> void:
	var k := 0
	while k < run.zones.size():
		var z: Dictionary = run.zones[k]
		if float(z["wait"]) > 0.0:
			z["wait"] = float(z["wait"]) - dt
			k += 1
			continue
		z["t"] = float(z["t"]) - dt
		if float(z["t"]) <= 0.0:
			run.zones.remove_at(k)
			continue
		var zd: Dictionary = z["zd"]
		var c: Vector2 = z["pos"]
		if z["kind"] == "burn":
			z["tick"] = float(z["tick"]) - dt
			if float(z["tick"]) <= 0.0:
				z["tick"] = float(zd.get("tick", 0.5))
				for i in run.enemies.living_within(c, float(z["r"])):
					run.enemies.apply_status(i, "burn", zd.get("burn", {"time": 1.0, "dps_mul": 0.15}), float(z["dmg"]), String(z["src"]))
		elif z["kind"] == "poison":   # Độc vụ (design/rogue-kits.md): corrode + slow what stands in it, every tick
			z["tick"] = float(z["tick"]) - dt
			if float(z["tick"]) <= 0.0:
				z["tick"] = float(zd.get("tick", 0.5))
				for i in run.enemies.living_within(c, float(z["r"])):
					run.enemies.apply_status(i, "poison", zd.get("poison", {"time": 1.5, "dps_mul": 0.4}), float(z["dmg"]), String(z["src"]))   # user 2026-12-02: it poisons
					run.enemies.apply_status(i, "corrode", {}, float(z["dmg"]), String(z["src"]))
					run.enemies.apply_status(i, "slow", zd.get("slow", {"mul": 0.6, "time": 0.7}), float(z["dmg"]), String(z["src"]))
		elif z["kind"] == "smoke":   # Rối loạn on what stands in it (no damage); the cloud keeps spreading
			var grow := clampf((float(z["life"]) - float(z["t"])) / maxf(0.01, float(zd.get("spread", 3.0))), 0.0, 1.0)
			z["r"] = lerpf(float(z["r0"]), float(z["r_max"]), grow)
			z["tick"] = float(z["tick"]) - dt
			if float(z["tick"]) <= 0.0:
				z["tick"] = float(zd.get("tick", 0.4))
				for i in run.enemies.living_within(c, float(z["r"])):
					run.enemies.apply_status(i, "confuse", zd.get("confuse", {"time": 1.5}), 0.0, String(z["src"]))
		elif z["kind"] == "rain":   # Mưa phi tiêu: one shuriken lands every "every" s at a random spot in the zone
			z["tick"] = float(z["tick"]) - dt
			while float(z["tick"]) <= 0.0:
				z["tick"] = float(z["tick"]) + float(zd.get("every", 0.1))
				var at: Vector2 = c + Vector2.from_angle(run.rng.randf() * TAU) * sqrt(run.rng.randf()) * float(z["r"])
				run._add_fx(String(z["sprite"]), "drop", float(z["sc"]), float(z["dmg"]), -1.0, at, String(z["src"]), float(z["kb"]))
		elif z["kind"] == "pulse":
			z["tick"] = float(z["tick"]) - dt
			if float(z["tick"]) <= 0.0:
				z["tick"] = float(z["tick"]) + float(z["every"])
				run.enemies.hit_circle(c, float(z["r"]), float(z["dmg"]) * float(zd.get("damage_mul", 0.35)), 30.0,
					String(z["src"]), run.on_hit(String(z["src"])))
				Sfx.play("zap")
		elif z["kind"] == "pull":
			var pull := float(zd.get("strength", 60.0)) * dt
			for i in run.enemies.living_within(c, float(z["r"])):
				if run.enemies.k_boss[run.enemies.kind[i]] == 1:
					continue
				var d: Vector2 = c - run.enemies.center_of(i)
				if d.length() > 2.0:
					run.enemies.pos[i] += d.normalized() * minf(pull, d.length())
		k += 1


## Burn zones drawn as scorched ground under the monsters, fading out at the end.
func draw_zones() -> void:
	for z in run.zones:
		if z["kind"] == "pulse" and float(z["wait"]) <= 0.0:   # the storm cloud lingers, bolts flickering
			var ps: SpriteSheet = z["sheet"]
			if ps.has_animation("linger"):
				var fade_p := clampf(float(z["t"]) / 0.4, 0.0, 1.0)
				ps.draw(run, "linger", float(z["life"]) - float(z["t"]), z["at"], float(z["sc"]), false, Color(1, 1, 1, fade_p))
			continue
		if not ["burn", "poison", "smoke"].has(z["kind"]) or float(z["wait"]) > 0.0:
			continue
		if bool(z["zd"].get("flames", false)):   # user 2026-12-03: fire has no fixed shape: drawn as rising particles
			draw_flames(z)
			continue
		var tiers: Array = z["zd"].get("sprite_tiers", [])
		var zname: String = String(tiers[clampi(int(run.levels.get(String(z["src"]), 1)) - 1, 0, tiers.size() - 1)]) if not tiers.is_empty() \
			else String(z["zd"].get("sprite", "scorch"))
		var sh: SpriteSheet = run.sheets.get(zname)
		if sh == null:
			continue
		var fade := clampf(float(z["t"]) / 0.6, 0.0, 1.0)
		var grow := 1.0
		if z["zd"].has("grow"):   # the arrow's fire streak swells up where it passes (no pop-in)
			grow = clampf((float(z["life"]) - float(z["t"])) / float(z["zd"]["grow"]), 0.3, 1.0)
		var pos: Vector2 = z["pos"]
		sh.draw(run, "loop", run.clock + pos.x * 0.013 + pos.y * 0.007, pos, float(z["r"]) / (sh.frame_size.x * 0.5) * grow, false, Color(1, 1, 1, fade))


## A patch of living fire (Phát tên xuyên trời's ground streak, user 2026-12-03: "hừng hực… mượt mà… làm gì có hình
## dạng cố định"): soft particles rise from it, drifting sideways and shrinking, white-yellow at the base to orange
## then red as they climb and fade; each patch has its own seed so no two flicker alike. It swells in when laid and
## dies down over its last 0.6 s.
func draw_flames(z: Dictionary) -> void:
	var life_k := clampf(float(z["t"]) / 0.6, 0.0, 1.0) * clampf((float(z["life"]) - float(z["t"])) / float(z["zd"].get("grow", 0.2)), 0.3, 1.0)
	FlameFx.patch(run, z["pos"], float(z["r"]), float(z.get("seed", 0.0)), run.clock, life_k)
