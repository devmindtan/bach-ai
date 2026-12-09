class_name RunCasts
extends RefCounted
## Casting of every active skill (moved out of run.gd); run.gd keeps a thin _cast.

var run: Node


func _init(p_run: Node) -> void:
	run = p_run


func cast(sid: String, ts: Dictionary, how: String) -> void:
	if how == "projectile" and not run._clone.is_empty() and not run._casting_clone:   # Phân thân: the shadow fires too
		run._casting_clone = true   # guards both nested casts against firing the shadow again
		run._clone_pass = false
		cast(sid, ts, how)
		var saved = run.player_pos
		run.player_pos = run._clone["pos"]
		run._clone_pass = true
		cast(sid, ts, how)
		run._clone_pass = false
		run._casting_clone = false
		run.player_pos = saved
		return
	var dmg = run.skill_damage(sid) * (float(run.cfg.get("clone", {}).get("damage_mul", 0.5)) if run._clone_pass else 1.0) * run._echo_mul
	var around: bool = bool(run.tree_mods(sid).get("around_hero", false))   # keystone: land on a ring round the hero
	var sc = run._sprite_scale * run.skill_size(sid)
	var sprite = run._skill_sprite(sid, ts)
	var center = run.player_pos + run._hit_center
	var kb = float(ts.get("knockback", 140.0))
	var to_target = run.attack_dir if run.attack_dir.length_squared() > 0.01 else Vector2.RIGHT
	var target_i = run.enemies.nearest(center, INF)
	if target_i >= 0:
		to_target = (run.enemies.center_of(target_i) - center).normalized()
	match how:
		"nearest":
			# one burst toward each of the nearest monsters (count: more of them);
			# anim_prefix plays the direction, at_target drops it on the monster
			var n = run._skill_count(sid, ts)
			var targets = run.enemies.nearest_n(center, n)
			if targets.is_empty():
				targets = [-1]
			elif ts.has("blink"):   # Ám kích (design/rogue-kits.md): step to just behind the nearest monster first
				var tc = run.enemies.center_of(targets[0])
				var through = (tc - center).normalized()
				run.player_pos = tc + through * float(ts["blink"]) - run._hit_center
				center = run.player_pos + run._hit_center
				run.face_left = through.x > 0.0   # turn back toward the monster just passed
				run._update_body()
			elif ts.has("lunge"):   # Liên trảm: a short step toward the nearest monster, stopping short of it
				var tc = run.enemies.center_of(targets[0])
				var step = maxf(0.0, minf(float(ts["lunge"]), center.distance_to(tc) - 28.0))
				run.player_pos += (tc - center).normalized() * step
				center = run.player_pos + run._hit_center
				run.face_left = tc.x < center.x
				run._update_body()
			var prefix = String(ts.get("anim_prefix", ""))
			var on_target = bool(ts.get("at_target", false))
			for k in mini(n, targets.size()):
				var dir = to_target
				var aim = center + to_target * float(ts.get("cast_range", 140.0))
				if int(targets[k]) >= 0:
					dir = (run.enemies.center_of(targets[k]) - center).normalized()
					aim = run.enemies.center_of(targets[k])
				if around:
					aim = KeystoneMods.ring(center, n, float(ts.get("ring_r", 90.0)), run.clock * 1.7)[k]
					dir = (aim - center).normalized()
				if bool(ts.get("at_hero", false)):   # Chém quét / Trọng kiếm / Tiếng hét: the arc starts at the hero, turned to the monster
					aim = center
				var anim = String(ts.get("anim", "burst"))
				if prefix != "":
					anim = run._fly_anim(sprite, prefix, dir)
				if on_target:
					# drop the effect so its damage area covers the monster (the
					# art's anchor is not its head: a hammer strike's box sits to
					# one side of the frame)
					var probe = SpriteHitbox.of(run.sheets.get(sprite), anim, Vector2.ZERO, sc)
					if probe != null:
						aim -= probe.center
				var nfx = run._add_fx(sprite, anim, sc, dmg, float(ts.get("duration", -1.0)), aim, sid, kb)
				if ts.has("rehit") and not nfx.is_empty():   # Tường lửa: hits again every rehit s while it lasts
					nfx["rehit"] = float(ts["rehit"])
		"mark":
			# Đánh dấu: keep the mark on a living monster in reach; else move it to the one with the most hp
			var lv = clampi(int(run.levels.get(sid, 1)) - 1, 0, 4)
			var muls: Array = ts.get("mark_mul", [0.25])
			run.enemies.mark_mul = float(muls[mini(lv, muls.size() - 1)])
			var cur = run.enemies.index_of_uid(run.enemies.mark_uid)
			if cur < 0 or run.enemies.center_of(cur).distance_to(center) > float(ts.get("cast_range", 420.0)):
				var best = -1
				for i in run.enemies.living_within(center, float(ts.get("cast_range", 420.0))):
					if best < 0 or run.enemies.hp[i] > run.enemies.hp[best]:
						best = i
				run.enemies.mark_uid = run.enemies.uid[best] if best >= 0 else -1
			run._mark_sprite = sprite
		"trap":
			# Bẫy gai: armed traps between the hero and the nearest monster (around the hero when none), at most trap_max
			# trap_life <= 0 (Mìn nổ, user 2026-12-03): it lies there for good until stepped on; at trap_max no new ones
			var forever = float(ts.get("trap_life", 8.0)) <= 0.0
			# extra_to_max (Bẫy gai, user 2026-12-09): added count (Đa phép, count cards) raises the cap on the field,
			# one cast still lays the level's count
			var to_max: bool = ts.get("extra_to_max", false)
			var lay: int = run._skill_count(sid, ts) - (run.amount_for(sid) if to_max else 0)
			var cap: int = int(ts.get("trap_max", 6)) + (run.amount_for(sid) if to_max else 0)
			for k in maxi(1, lay):
				if forever and run._traps.filter(func(x: Dictionary) -> bool: return x["sid"] == sid).size() >= cap:
					break
				var spot = center + to_target.rotated((k - 1) * 0.6) * 90.0
				if target_i >= 0:
					spot = center.lerp(run.enemies.center_of(target_i), 0.55) + Vector2(run.rng.randf_range(-24, 24), run.rng.randf_range(-24, 24))
				run._traps.append({"pos": spot, "sid": sid, "life": INF if forever else float(ts.get("trap_life", 8.0)), "dmg": dmg, "sc": sc,
					"sprite": sprite, "kb": kb, "trigger": trap_trigger(run, ts, sprite, sc)})
			while run._traps.filter(func(x: Dictionary) -> bool: return x["sid"] == sid).size() > cap:
				for j in run._traps.size():   # timed traps: the oldest of this skill goes
					if run._traps[j]["sid"] == sid:
						run._traps.remove_at(j)
						break
		"rain":
			# Mưa phi tiêu (user 2026-12-03): a cloud of shurikens rains on the thickest crowd for "duration" s, one
			# landing every "every" s at a random spot within rain_radius, each its own small hit
			var near_r = run.enemies.living_within(center, float(ts.get("cast_range", 300.0)))
			var pts_r: Array = near_r.map(func(i: int) -> Vector2: return run.enemies.pos[i])
			var picks_r = run.crowd_pick(pts_r, float(ts.get("crowd_radius", 60.0)), 1) if not pts_r.is_empty() else []
			var spot: Vector2 = pts_r[picks_r[0]] if not picks_r.is_empty() else center + to_target * 120.0
			var durs_r: Variant = ts.get("duration", 2.0)
			var life_r = float(durs_r[clampi(int(run.levels.get(sid, 1)) - 1, 0, (durs_r as Array).size() - 1)]) if durs_r is Array else float(durs_r)
			run.zones.append({"kind": "rain", "pos": spot, "r": float(ts.get("rain_radius", 70.0)) * run.skill_size(sid), "wait": 0.0,
				"t": life_r, "life": life_r, "tick": 0.0, "src": sid, "dmg": dmg, "zd": ts, "sprite": sprite, "sc": sc, "kb": kb})
		"beam":
			# Phát tên xuyên trời (user 2026-12-03): the archer draws for "charge" s, then one long line of light flies
			# out toward the nearest monster and hits every monster on it once
			run._beams.append({"dir": to_target.normalized() if to_target != Vector2.ZERO else Vector2.RIGHT,
				"t": -float(ts.get("charge", 0.8)), "sid": sid, "dmg": dmg, "kb": kb, "sprite": sprite, "sc": sc,
				"len": float(ts.get("beam_len", 520.0)) * run.range_mul(), "w": float(ts.get("beam_width", 14.0)) * run.skill_size(sid),
				"life": float(ts.get("beam_life", 0.45)), "fired": false})
		"wire":
			# Dây thép (user 2026-12-02, "bẫy dây giăng"): a wire across the monsters' way, between the hero and the
			# thickest crowd, square to that line; it lasts and cuts what walks through it until it snaps
			var near = run.enemies.living_within(center, float(ts.get("cast_range", 300.0)))
			var pts: Array = near.map(func(i: int) -> Vector2: return run.enemies.center_of(i))
			var picks = run.crowd_pick(pts, float(ts.get("crowd_radius", 60.0)), run._skill_count(sid, ts)) if not pts.is_empty() else []
			var lv = clampi(int(run.levels.get(sid, 1)) - 1, 0, 4)
			for k in maxi(1, picks.size()):
				var at: Vector2 = center + to_target * 90.0 if picks.is_empty() else center.lerp(pts[picks[k]], 0.6)
				var way = (at - center).normalized() if at.distance_to(center) > 1.0 else to_target
				var half = way.orthogonal() * float(ts.get("wire_len", 150.0)) * 0.5 * float(run.stats.get("area", 1.0))
				var lifes: Array = ts.get("wire_life", [5.0])
				var cutss: Array = ts.get("wire_cuts", [6])
				run._wires.append({"a": at - half, "b": at + half, "sid": sid, "dmg": dmg, "kb": kb, "t": 0.0,
					"life": float(lifes[mini(lv, lifes.size() - 1)]), "cuts": int(cutss[mini(lv, cutss.size() - 1)]),
					"rehit": float(ts.get("rehit", 0.6)), "cd": {}})
				Sfx.skill(sid)
			while run._wires.size() > int(ts.get("wire_max", 3)):
				run._wires.pop_front()
		"orbit":
			# Lốc dao (design/rogue-kits.md): the spin follows the hero for duration (by level), cutting every rehit s
			var durs: Variant = ts.get("duration", 2.5)
			var life = float(durs[clampi(int(run.levels.get(sid, 1)) - 1, 0, (durs as Array).size() - 1)]) if durs is Array else float(durs)
			var fx = run._add_fx(sprite, String(ts.get("anim", "spin")), sc, dmg, life, null, sid, kb)
			if not fx.is_empty():
				fx["rehit"] = float(ts.get("rehit", 0.3))
				if ts.has("finale"):   # Lốc dao (user 2026-12-03): when the spin ends its blades fly out
					fx["finale"] = ts["finale"]
		"pet":
			# Chim ưng: the companion dives at the monster with the most hp in cast_range
			# user 2026-12-03: each extra cast (count, +1 lượt) is one more hawk; each dives at its own monster,
			# toughest first, a little after the one before
			var cands = run.enemies.living_within(center, float(ts.get("cast_range", 360.0)))
			cands.sort_custom(func(x: int, y: int) -> bool: return run.enemies.hp[x] > run.enemies.hp[y])
			run._step_pets(0.0)
			for k in mini(run._skill_count(sid, ts), cands.size()):
				var key = run._pet_key(sid, k)
				if not run._pets.has(key):
					continue
				var best: int = cands[k]
				var pet: Dictionary = run._pets[key]
				pet["state"] = "wait"
				pet["delay"] = 0.15 * k
				pet["target"] = run.enemies.center_of(best)
				var side = -1.0 if run.enemies.center_of(best).x >= center.x else 1.0   # it stoops from behind the hero
				pet["sky"] = run.enemies.center_of(best) + Vector2(side * float(ts.get("stoop_dx", 160.0)), -float(ts.get("stoop_dy", 220.0)))
				pet["dmg"] = dmg
				pet["sc"] = sc
				pet["sprite"] = sprite
				pet["kb"] = kb
		"self":
			# count: pulses 0.25 s apart
			for k in run._skill_count(sid, ts):
				run._delayed.append({"t": 0.25 * k, "sid": sid, "sprite": sprite, "sc": sc, "dmg": dmg, "kb": kb,
					"anim": String(ts.get("anim", "burst")), "under": bool(ts.get("under_hero", false)),
					"life": float(ts.get("duration", -1.0))})   # a looping spin (Khiên chấn) needs its own time
		"random":
			var pool_i = run.enemies.living_within(center, float(ts.get("cast_range", 300.0)))
			# a ranged skill (min_range) skips monsters close to the hero while farther ones exist
			var min_r = float(ts.get("min_range", 0.0))
			if min_r > 0.0:
				var far = pool_i.filter(func(i: int) -> bool: return run.enemies.pos[i].distance_to(center) >= min_r)
				if not far.is_empty():
					pool_i = far
			if around:
				for p_r: Vector2 in KeystoneMods.ring(center, run._skill_count(sid, ts), float(ts.get("ring_r", 90.0)), run.clock * 1.7):
					run._add_fx(sprite, String(ts.get("anim", "burst")), sc, dmg, float(ts.get("duration", -1.0)), p_r, sid, kb)
				pool_i.clear()
			for k in run._skill_count(sid, ts):
				if pool_i.is_empty():
					break
				var i: int = pool_i.pop_at(run.rng.randi() % pool_i.size())
				run._add_fx(sprite, String(ts.get("anim", "burst")), sc, dmg, float(ts.get("duration", -1.0)), run.enemies.pos[i], sid, kb)
		"crowd":
			# Cột thánh quang (2026-11-22): each column on the thickest crowd left, the next ones on other crowds
			var near = run.enemies.living_within(center, float(ts.get("cast_range", 300.0)))
			if near.size() > 60:   # nearest 60 are enough, keeps it O(60^2)
				near.sort_custom(func(x: int, y: int) -> bool: return run.enemies.pos[x].distance_squared_to(center) < run.enemies.pos[y].distance_squared_to(center))
				near.resize(60)
			var pts: Array = near.map(func(i: int) -> Vector2: return run.enemies.pos[i])
			var picked: Array = run.crowd_pick(pts, float(ts.get("crowd_radius", 60.0)), run._skill_count(sid, ts))
			if around:
				pts = KeystoneMods.ring(center, run._skill_count(sid, ts), float(ts.get("ring_r", 90.0)), run.clock * 1.7)
				picked = range(pts.size())
			for j: int in picked:
				if ts.has("lob"):   # Bom nổ (user 2026-12-03): thrown in an arc, lands, the fuse flashes, then it blows
					var lb: Dictionary = ts["lob"]
					run._lobs.append({"from": center, "to": pts[j], "t": 0.0, "flight": float(lb.get("flight", 0.5)),
						"fuse": float(lb.get("fuse", 0.3)), "height": float(lb.get("height", 70.0)), "sprite": sprite, "sc": sc,
						"dmg": dmg, "sid": sid, "kb": kb, "anim": String(ts.get("anim", "burst"))})
					continue
				var cfx = run._add_fx(sprite, String(ts.get("anim", "burst")), sc, dmg, float(ts.get("duration", -1.0)), pts[j], sid, kb)
				if ts.has("rehit") and not cfx.is_empty():   # Hố đen: grinds what it holds every rehit s
					cfx["rehit"] = float(ts["rehit"])
		"projectile":
			# fired at the nearest monster; several fan out 12 degrees apart
			var n = run._skill_count(sid, ts)
			var speed = float(ts.get("speed", 340.0))
			var charge = 0.0   # Tên tích lực (design/rogue-kits.md): share of charge_time the hero has stood still
			if ts.has("charge_time"):
				charge = clampf(run.still_t / maxf(0.01, float(ts["charge_time"])), 0.0, 1.0)
				dmg *= 1.0 + charge * float(ts.get("charge_mul", 1.0))
				sc *= 1.0 + charge * float(ts.get("charge_size", 0.5))
			var seek_t: Array = run.enemies.nearest_n(center, n) if bool(ts.get("seek", false)) else []
			for k in n:
				var dv = to_target.rotated(deg_to_rad(12.0 * (k - (n - 1) * 0.5)))
				if k < seek_t.size():   # Kiếm bay: each sword flies at its own monster, not a fan
					dv = (run.enemies.center_of(seek_t[k]) - center).normalized()
				var anim = run._fly_anim(sprite, String(ts.get("anim_prefix", "fly_")), dv)
				# leaves from in front of the hero, not from its face (user 2026-11-18)
				var fx = run._add_fx(sprite, anim, sc, 0.0, float(ts.get("duration", 1.2)) * run.range_mul(), center + dv * 18.0, sid, kb)
				if fx.is_empty():
					continue
				fx["vel"] = dv * speed
				if bool(ts.get("boomerang", false)):   # Dao hồi (design/rogue-kits.md): out for out_time s, then home back
					var outs: Array = ts.get("out_time", [0.4])
					var out_max = float(outs[clampi(int(run.levels.get(sid, 1)) - 1, 0, outs.size() - 1)])
					fx["boomerang"] = out_max
					if bool(ts.get("out_by_range", false)):   # user 2026-12-03: turns at the nearest monster, so a close one = a quick loop
						var near = run.enemies.nearest_n(center, 1)
						if not near.is_empty():
							var reach = run.enemies.center_of(near[0]).distance_to(center) + 12.0
							fx["boomerang"] = clampf(reach / speed, float(ts.get("out_min", 0.08)), out_max)
					fx["prefix"] = String(ts.get("anim_prefix", "fly_"))
				var bounces: Array = ts.get("bounce", [0])   # Tên nảy (design/rogue-kits.md): bounces by level
				fx["bounce"] = int(bounces[clampi(int(run.levels.get(sid, 1)) - 1, 0, bounces.size() - 1)]) + int(run.tree_mods(sid).get("bounce", 0))
				fx["bounce_range"] = float(ts.get("bounce_range", 180.0))
				fx["bounce_mul"] = float(ts.get("bounce_mul", 0.1))
				fx["prefix"] = String(ts.get("anim_prefix", "fly_"))
				fx["shot"] = {"damage": dmg, "explode": bool(ts.get("explode", false)), "pierce": int(ts.get("pierce", 0)) + int(round(charge * float(ts.get("charge_pierce", 0)))),
					"impact": String(ts.get("impact", "impact")), "wait": 0.0,
					"impact_sprite": run._tier_name(ts.get("impact_tiers", []), sid)}
		"wave":
			# Sóng kiếm (cleave-wave-redesign.md): a fan toward the nearest monster, widening as it flies,
			# each monster hit once; level >= split.from breaks into small blades at the end
			var lv = int(run.levels.get(sid, 1))
			var spreads: Array = ts.get("spread_deg", [0])
			var spread = float(spreads[clampi(lv - 1, 0, spreads.size() - 1)])
			for deg: float in run.wave_fan(run._skill_count(sid, ts), spread):
				var dv = to_target.normalized().rotated(deg_to_rad(deg))
				run._launch_wave(sprite, ts, dv, center, sc, dmg, sid, kb, float(ts.get("duration", 0.9)), lv, true)


## How near (px, from the trap to a monster's feet) a trap springs: "trigger" in the skill data, else the radius of
## the trap as drawn, the sprite's hit circle times its draw scale (user 2026-12-09: a fixed 22 px was smaller than
## the 30-38 px trap on the ground, so a monster stood on its edge and nothing happened).
static func trap_trigger(run: Node, ts: Dictionary, sprite: String, sc: float) -> float:
	if ts.has("trigger"):
		return float(ts["trigger"])
	var sh: SpriteSheet = run.sheets.get(sprite)
	var hb := SpriteHitbox.of(sh, "burst", Vector2.ZERO, sc * float(sh.meta.get("px_scale", 1.0))) if sh != null else null
	return hb.radius if hb != null and hb.radius > 0.0 else 22.0
