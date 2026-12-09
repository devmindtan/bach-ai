extends RefCounted
## Unit tests for area-of-effect skill hitboxes: a monster the player sees inside
## the effect must take damage. The spatial hash is keyed by the monster's feet
## while hitboxes live in body space (a lightning bolt's hit box sits ~45 px above
## the feet) and a boss body is wider than 32 px, so the query padding has to
## cover both (lesson 2026-11-17: lightning / meteor / holy column hit nothing).

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


## A monster whose body centre sits [param up] px above its feet (a tall sprite:
## feet at the bottom of the frame, body in the middle).
func _tall() -> Enemies:
	var monsters := {
		"bolt": {"sprite": "bolt", "behaviour": "chase", "hp": 100.0, "damage": 1.0, "speed": 30.0, "xp": 1.0, "scale": 2},
	}
	var cfg := {"world": {"spawn_ring": [700.0, 800.0], "despawn_distance": 1300.0, "arena_half": 1400.0},
		"separation": {"cell": 48.0, "push": 60.0}, "max_enemies": 50}
	# 24x72 frame, anchor at the feet [12, 62]; body centre [12, 30] -> 64 px above the feet at scale 2
	var sheet := SpriteSheet.from_meta("bolt", {"frames": 1, "frame_size": [24, 72], "fps": 8.0, "anchor": [12.0, 62.0],
		"body": {"anim": "default", "center": [12.0, 30.0], "radius": 8.0}})
	var e := Enemies.new(monsters, cfg, {"bolt": sheet}, 1)
	e.player_hit_radius = 14.0
	return e


## A monster whose body circle is centred on its feet (a flat slime), body radius 10.
func _flat(radius := 10.0) -> Enemies:
	var monsters := {
		"blob": {"sprite": "blob", "behaviour": "chase", "hp": 100.0, "damage": 1.0, "speed": 30.0, "xp": 1.0, "scale": 2},
	}
	var cfg := {"world": {"spawn_ring": [700.0, 800.0], "despawn_distance": 1300.0, "arena_half": 1400.0},
		"separation": {"cell": 48.0, "push": 60.0}, "max_enemies": 50}
	var sheet := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": radius * 0.5}})
	var e := Enemies.new(monsters, cfg, {"blob": sheet}, 1)
	e.player_hit_radius = 14.0
	return e


func _settle(e: Enemies) -> void:
	e.step(0.0001, Vector2(0, 300), Vector2(0, 300))


func _rect(center: Vector2, half_w: float, half_h: float) -> SpriteHitbox:
	var hb := SpriteHitbox.new()
	hb.shape = "rect"
	hb.center = center
	hb.half_w = half_w
	hb.half_h = half_h
	hb.active_to = INF
	return hb


func _circle(center: Vector2, radius: float) -> SpriteHitbox:
	var hb := SpriteHitbox.new()
	hb.shape = "circle"
	hb.center = center
	hb.radius = radius
	hb.active_to = INF
	return hb


## A bolt-like effect (lightning, meteor, holy column) draws its hit box ~45 px
## above the feet the hash is keyed by; it must still hit the monster standing there.
func test_rect_hit_box_finds_the_monster_below_it() -> void:
	var e := _tall()
	e.spawn("bolt", Vector2(100, 0))
	_settle(e)
	var hits := e.hit_box(_rect(Vector2(100, -45), 33.0, 32.0), 10.0)
	_check(hits == 1, "a monster whose body is inside the bolt's box must be hit, hits=%d" % hits)
	_check(e.hp[0] < 100.0, "and take the damage, hp=%s" % e.hp[0])


## A wide floor effect (quake, stomp) reaches monsters away from its centre; the
## hash query must cover the whole rectangle, not a 32 px circle.
func test_rect_hit_box_reaches_its_corner() -> void:
	var e := _flat()
	e.spawn("blob", Vector2(55, 0))
	_settle(e)
	var hits := e.hit_box(_rect(Vector2.ZERO, 60.0, 45.0), 10.0)
	_check(hits == 1, "a monster inside the rect's right part must be hit, hits=%d" % hits)


## A boss body is wider than the old 32 px padding: its edge touching a circle
## must count as a hit.
func test_circle_hit_box_reaches_a_boss_body() -> void:
	var e := _flat(84.0)   # body radius 42 px (a boss)
	e.spawn("blob", Vector2(80, 0))
	_settle(e)
	var hits := e.hit_box(_circle(Vector2.ZERO, 40.0), 10.0)
	_check(hits == 1, "a boss whose body overlaps the circle edge must be hit, hits=%d" % hits)


# --- the whole cast path -----------------------------------------------------

## A run with real skill data and sprites, and one flat monster to hit.
func _run(cls: String, levels: Dictionary) -> Node:
	var r: Node = Run.new()
	var classes := GameData.load_json("res://assets/data/classes.json")
	r.class_data = classes[cls]
	r.pool = GameData.load_json("res://assets/data/" + String(classes[cls]["upgrades"]))
	r.base_stats = classes[cls]["stats"]
	r.levels = levels.duplicate()
	r.milestones = Milestones.load_default()
	r._recompute_stats()
	r.rng = RandomNumberGenerator.new()
	r.rng.seed = 3
	r.sheets = {}
	for sk: String in r.pool.get("skills", {}):
		var sd: Dictionary = r.pool["skills"][sk]
		for n: Variant in Array(sd.get("tier_sprites", [sd.get("sprite", sk)])) + Array(sd.get("impact_tiers", [])) + Array(sd.get("zone", {}).get("sprite_tiers", [])):   # blasts too, as the run loads
			r.sheets[String(n)] = SpriteSheet.load_dir("res://assets/sprites/custom/" + String(n), String(n))
		r.sheets[String(sd.get("sprite", sk))] = SpriteSheet.load_dir("res://assets/sprites/custom/" + String(sd.get("sprite", sk)), String(sd.get("sprite", sk)))
	r.enemies = _flat()
	return r


## Steps the effects until they finish (their animations are under a second).
func _run_fx(r: Node) -> void:
	for i in 240:
		if r._fx.is_empty():
			return
		r._step_fx(1.0 / 60.0)


## Meteor (random, a tall rect box) must damage the monster it lands on.
func test_random_cast_damages_the_monster_it_lands_on() -> void:
	var r := _run("mage", {"meteor": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(120, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["meteor"]
	r._cast("meteor", ts, "random")
	_check(not r._fx.is_empty(), "the meteor cast must create its effect")
	_run_fx(r)
	_check(e.hp[0] < 100.0, "the monster under the meteor must take damage, hp=%s" % e.hp[0])
	r.free()


## A quake rift (random, a circle on the monster) must damage the monster it opens under.
func test_random_circle_cast_damages_the_monster_it_opens_under() -> void:
	var r := _run("knight", {"earthquake": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(100, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["earthquake"]
	r._cast("earthquake", ts, "random")
	_check(not r._fx.is_empty(), "the quake cast must create its effect")
	_run_fx(r)
	_check(e.hp[0] < 100.0, "the monster over the rift must take damage, hp=%s" % e.hp[0])
	r.free()


## A burst cast at the nearest monster must not fly past it: a monster hugging
## the hero has to be hit (the burst used to always land cast_range px away).
func test_nearest_cast_does_not_overshoot_a_close_monster() -> void:
	var r := _run("knight", {"earth_strike": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(40, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["earth_strike"]
	r._cast("earth_strike", ts, "nearest")
	_check(not r._fx.is_empty(), "the stomp cast must create its effect")
	_run_fx(r)
	_check(e.hp[0] < 100.0, "a monster 40 px away must be hit, hp=%s" % e.hp[0])
	r.free()


## The god hammer falls on the nearest monster, however far in its reach it is,
## and its strike_* animation is played (it used to ask for "burst" and draw nothing).
func test_god_hammer_falls_on_the_nearest_monster() -> void:
	var r := _run("knight", {"blade_arc": 1})
	# the knight pool does not own god_hammer in a plain run: give it the reward
	r.rewards.append("god_hammer")
	r.apply_rewards()
	r._recompute_stats()
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(200, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["god_hammer"]
	r._cast("god_hammer", ts, "nearest")
	_check(not r._fx.is_empty(), "the hammer must draw an effect")
	_run_fx(r)
	_check(e.hp[0] < 100.0, "the hammer must hit the monster it falls on, hp=%s" % e.hp[0])
	r.free()


## User 2026-11-26: the archer and assassin burst skills (lib/roguefx.py) must create their effect and damage a
## monster where they land.
func test_archer_and_assassin_bursts_damage_the_monster() -> void:
	for pair: Array in [["archer", "arrow_rain", "crowd"],
			["assassin", "smoke_bomb", "self"], ["assassin", "shadow_strike", "nearest"]]:
		var sid := String(pair[1])
		var r := _run(String(pair[0]), {sid: 1})
		var e: Enemies = r.enemies
		e.spawn("blob", Vector2(30, 0) if String(pair[2]) == "self" else Vector2(120, 0))
		_settle(e)
		r._cast(sid, r.pool["skills"][sid], String(pair[2]))
		for dc: Dictionary in r._delayed:   # "self" pulses wait in _delayed; the run's skill step adds them at the hero
			r._add_fx(dc["sprite"], dc["anim"], dc["sc"], dc["dmg"], -1.0, r.player_pos + r._hit_center, dc["sid"], dc["kb"])
		r._delayed.clear()
		_check(not r._fx.is_empty(), "%s: the cast must create its effect" % sid)
		_run_fx(r)
		_check(e.hp[0] < 100.0, "%s: the monster must take damage, hp=%s" % [sid, e.hp[0]])
		r.free()


## design/rogue-kits.md, Tên nảy: an arrow with "bounce" hits a monster, then turns to the next nearest one it has
## not hit and hits it too, a little harder each bounce.
func test_ricochet_arrow_bounces_to_the_next_monster() -> void:
	var r := _run("archer", {"ricochet": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(90, 0))
	e.spawn("blob", Vector2(90, 110))
	_settle(e)
	r._cast("ricochet", r.pool["skills"]["ricochet"], "projectile")
	_check(not r._fx.is_empty(), "the cast fires an arrow")
	for i in 240:
		if r._fx.is_empty():
			break
		r._step_fx(1.0 / 60.0)
	_check(e.hp[0] < 100.0, "the first monster is hit, hp=%s" % e.hp[0])
	_check(e.hp[1] < 100.0, "the arrow bounces to the second monster, hp=%s" % e.hp[1])


## design/rogue-kits.md, Dao hồi: the dagger flies out, turns back to the hero and hits the same monster again on the
## way back, then ends at the hero.
func test_boomerang_dagger_hits_out_and_back() -> void:
	var r := _run("assassin", {"boomerang": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(70, 0))
	_settle(e)
	r._cast("boomerang", r.pool["skills"]["boomerang"], "projectile")
	var turned := false
	for i in 300:
		if r._fx.is_empty():
			break
		r._step_fx(1.0 / 60.0)
		for f: Dictionary in r._fx:
			if f.has("vel") and Vector2(f["vel"]).x < 0.0:
				turned = true
	_check(turned, "the dagger turns back toward the hero")
	_check(int(e.hits_by.get("boomerang", 0)) >= 2, "it hits on the way out and back, hits=%s" % e.hits_by.get("boomerang", 0))
	_check(r._fx.is_empty(), "it ends when it comes back")
	r.free()


## Dao hồi (user 2026-12-03): the dagger turns at the nearest monster (a close one = a short loop) and, with no
## cooldown, is thrown again the moment it is back in the hand.
func test_boomerang_turns_at_the_monster_and_is_rethrown_once_back() -> void:
	var r := _run("assassin", {"boomerang": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(40, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["boomerang"]
	r._cast("boomerang", ts, "projectile")
	var near_out := float(r._fx[0]["boomerang"])
	r._fx.clear()
	e.pos[0] = Vector2(150, 0)
	_settle(e)
	r._cast("boomerang", ts, "projectile")
	var far_out := float(r._fx[0]["boomerang"])
	_check(near_out < far_out, "a closer monster gives a shorter flight: %.2f vs %.2f s" % [near_out, far_out])
	r._fx.clear()
	r._tier_cd["boomerang"] = 99.0   # a long cooldown must not hold it back
	r._skills(1.0 / 60.0)
	_check(r._in_flight("boomerang"), "thrown at once with nothing in flight")
	var n: int = r._fx.size()
	r._skills(1.0 / 60.0)
	_check(r._fx.size() == n, "not thrown again while it is still out")
	r.free()


## Chim ưng (user 2026-12-03, "nhiều chim thì đậu ở đâu", chose "bay lượn vòng trên cao"): each extra cast is one
## more hawk circling high above the head, spread round the ring; on a cast each dives at its own monster.
func test_extra_casts_bring_more_hawks_each_on_its_own_target() -> void:
	var r := _run("archer", {"hawk": 1})
	r.stats["amount"] = 1   # +1 lượt
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(120, 0))
	e.spawn("blob", Vector2(160, 80))
	_settle(e)
	e.hp[0] = 300.0
	e.hp_cap[0] = 300.0
	e.hp[1] = 200.0
	e.hp_cap[1] = 200.0
	for i in 30:
		r._step_pets(1.0 / 60.0)
	_check(r._pets.has("hawk") and r._pets.has("hawk#1"), "two hawks are out, pets %s" % [r._pets.keys()])
	var home: Vector2 = r.player_pos + r._hit_center
	var p0: Vector2 = r._pets["hawk"]["pos"]
	var p1: Vector2 = r._pets["hawk#1"]["pos"]
	_check(p0.y < home.y - 40.0 and p1.y < home.y - 40.0, "both circle high above the head, not on the hero: %s, %s" % [p0, p1])
	_check(p0.distance_to(p1) > 40.0, "spread round the ring, %.0f px apart" % p0.distance_to(p1))
	r._cast("hawk", r.pool["skills"]["hawk"], "pet")
	for i in 150:
		r._step_pets(1.0 / 60.0)
		r._step_fx(1.0 / 60.0)
	_check(e.hp[0] < 300.0 and e.hp[1] < 200.0, "each hawk struck its own monster: %s, %s" % [e.hp[0], e.hp[1]])
	r.free()


## design/rogue-kits.md, Chim ưng: a companion that stays by the hero all run; on its cooldown it dives at the monster
## with the most hp in reach, rakes it, and flies back.
func test_companion_hawk_dives_at_the_toughest_monster() -> void:
	var r := _run("archer", {"hawk": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(60, 0))
	e.spawn("blob", Vector2(150, 40))
	_settle(e)
	e.hp[1] = 300.0   # the toughest
	e.hp_cap[1] = 300.0
	r._step_pets(0.1)
	_check(r._pets.has("hawk"), "the hawk is out with the hero")
	r._cast("hawk", r.pool["skills"]["hawk"], "pet")
	var highest := 1e9   # user 2026-12-03: it climbs high and stoops from the sky, not a flat dash
	for i in 120:
		r._step_pets(1.0 / 60.0)
		r._step_fx(1.0 / 60.0)
		highest = minf(highest, (r._pets["hawk"]["pos"] as Vector2).y)
	_check(highest < e.center_of(1).y - 150.0, "it climbs well above the target first (top y %.0f)" % highest)
	_check(e.hp[1] < 300.0, "it rakes the toughest monster, hp=%s" % e.hp[1])
	_check(is_equal_approx(e.hp[0], 100.0), "not the nearest one, hp=%s" % e.hp[0])
	_check(String(r._pets["hawk"]["state"]) == "idle", "it flies back to the hero")
	r.free()


## design/rogue-kits.md, Lốc dao: daggers circle the hero for the skill's duration and keep cutting a monster in the
## ring (it is hit again every rehit s), then stop.
func test_blade_orbit_keeps_cutting_round_the_hero() -> void:
	var r := _run("assassin", {"blade_ring": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(62, 0))   # user 2026-12-03: the ring spins wide (~70 px), not hugging the hero
	_settle(e)
	r._cast("blade_ring", r.pool["skills"]["blade_ring"], "orbit")
	_check(not r._fx.is_empty(), "the daggers come out")
	for i in 60:
		r._step_fx(1.0 / 60.0)
	_check(int(e.hits_by.get("blade_ring", 0)) >= 2, "a monster in the ring is cut more than once, hits=%s" % e.hits_by.get("blade_ring", 0))
	for i in 100:   # 2.67 s: the 2.5 s spin is over
		r._step_fx(1.0 / 60.0)
	var flung: Array = r._fx.filter(func(f: Dictionary) -> bool: return f.has("vel"))
	_check(flung.size() == 3, "when the spin ends its 3 blades fly out (level 1), got %d" % flung.size())
	for i in 200:
		r._step_fx(1.0 / 60.0)
	_check(r._fx.is_empty(), "the blades fly off and are gone")
	r.free()


## Regression 2026-11-26: crit chance / mul, Kết liễu and Liên hoàn reached the monsters only when the character
## panel built its breakdown; Ám sát's +15% crit did nothing in a run where the panel was never opened.
func test_hit_stats_reach_the_monsters_without_the_panel() -> void:
	var r := _run("assassin", {"execute": 5, "combo": 1})
	r._recompute_stats()
	var e: Enemies = r.enemies
	_check(e.crit_chance >= 0.15, "Ám sát crit chance reaches the monsters, got %s" % e.crit_chance)
	_check(e.execute_below > 0.1, "Kết liễu reaches the monsters, got %s" % e.execute_below)
	_check(e.combo_per > 0.0, "Liên hoàn reaches the monsters, got %s" % e.combo_per)
	r.free()


## design/rogue-kits.md, Bẫy gai: the cast lays an armed trap on the ground; nothing happens until a monster steps on
## it, then the thorns spring and hurt it.
func test_thorn_trap_waits_until_a_monster_steps_on_it() -> void:
	var r := _run("archer", {"thorn_trap": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(220, 0))
	_settle(e)
	r._cast("thorn_trap", r.pool["skills"]["thorn_trap"], "trap")
	_check(r._traps.size() == 1, "one trap is laid, got %d" % r._traps.size())
	for i in 30:
		r._step_traps(1.0 / 60.0)
	_check(r._traps.size() == 1 and is_equal_approx(e.hp[0], 100.0), "it waits while no monster is on it")
	e.pos[0] = Vector2(r._traps[0]["pos"])   # the monster walks onto it
	_settle(e)
	r._step_traps(1.0 / 60.0)
	_check(r._traps.is_empty(), "it springs")
	_run_fx(r)
	_check(e.hp[0] < 100.0, "the thorns hurt the monster on it, hp=%s" % e.hp[0])
	r.free()


## User 2026-12-09 ("hitbox của bẫy gai… đi qua 1 đoạn mới kích hoạt"): the trap lies on the ground but measured
## to the monster's body centre, so a tall monster had its feet on the trap and walked on before it sprang.
func test_thorn_trap_springs_when_the_feet_reach_it() -> void:
	var r := _run("archer", {"thorn_trap": 1})
	r.enemies = _tall()
	var e: Enemies = r.enemies
	e.spawn("bolt", Vector2(220, 0))
	_settle(e)
	r._cast("thorn_trap", r.pool["skills"]["thorn_trap"], "trap")
	e.pos[0] = Vector2(r._traps[0]["pos"]) + Vector2(10, 0)   # feet on the trap, body 64 px above it
	_settle(e)
	r._step_traps(1.0 / 60.0)
	_check(r._traps.is_empty(), "the trap springs under the monster's feet")
	r.free()


## The trap springs as far out as it is drawn: a monster's feet on its drawn edge set it off.
func test_thorn_trap_springs_at_its_drawn_edge() -> void:
	var r := _run("archer", {"thorn_trap": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(220, 0))
	_settle(e)
	r._cast("thorn_trap", r.pool["skills"]["thorn_trap"], "trap")
	var trig := float(r._traps[0]["trigger"])
	_check(trig >= 28.0, "trigger %s px is smaller than the ~30 px trap drawn on the ground" % trig)
	e.pos[0] = Vector2(r._traps[0]["pos"]) + Vector2(trig - 2.0, 0)
	_settle(e)
	r._step_traps(1.0 / 60.0)
	_check(r._traps.is_empty(), "feet on the drawn edge do not spring the trap")
	r.free()


## User 2026-12-09 ("tăng số lượng đặt trên sân thôi không phải là 2 cái 1 lần"): Đa phép on Bẫy gai raises how
## many traps may lie on the field, not how many one cast lays.
func test_extra_count_raises_the_thorn_trap_cap_not_the_cast() -> void:
	var r := _run("archer", {"thorn_trap": 1})
	var ts: Dictionary = r.pool["skills"]["thorn_trap"]
	r.add_skill_extra("thorn_trap", 1)   # Đa phép
	r._cast("thorn_trap", ts, "trap")
	_check(r._traps.size() == 1, "one cast lays %d traps, want 1" % r._traps.size())
	for k in int(ts.get("trap_max", 6)) + 4:
		r._cast("thorn_trap", ts, "trap")
	_check(r._traps.size() == int(ts.get("trap_max", 6)) + 1, "field holds %d traps, want trap_max + 1" % r._traps.size())
	r.free()


## Tường lửa (user 2026-12-03: "cast theo hướng của quái vật… linh hoạt ngang dọc chéo"): the wall lies across the
## way to the monster, so with a monster down-right a monster beside it along the wall is burnt, one behind it is not.
func test_fire_wall_lies_across_the_way_to_the_monster() -> void:
	var r := _run("mage", {"fire_wall": 1})
	var e: Enemies = r.enemies
	var hc: Vector2 = r.player_pos + r._hit_center
	var d := Vector2(1, 1).normalized()
	var tgt := hc + d * 150.0
	for p: Vector2 in [tgt, tgt + d.orthogonal() * 50.0, tgt + d * 60.0]:   # the target, beside it along the wall, behind it
		e.spawn("blob", Vector2.ZERO)
		var i := e.count - 1
		e.pos[i] = p - (e.center_of(i) - e.pos[i])
	_settle(e)
	r._cast("fire_wall", r.pool["skills"]["fire_wall"], "nearest")
	for i in 40:
		r._step_fx(1.0 / 60.0)
	_check(e.hp[0] < 100.0, "the target is burnt, hp=%s" % e.hp[0])
	_check(e.hp[1] < 100.0, "the one beside it along the diagonal wall too, hp=%s" % e.hp[1])
	_check(is_equal_approx(e.hp[2], 100.0), "the one behind the wall is not, hp=%s" % e.hp[2])
	r.free()


## Mưa phi tiêu (user 2026-12-03, replaces Lốc phi tiêu which orbited like Lốc dao): shurikens rain on the crowd
## away from the hero for the skill's time and cut what is under them; nothing spins round the hero.
func test_shuriken_rain_falls_on_the_crowd_for_a_while() -> void:
	var r := _run("assassin", {"shuriken_storm": 1})
	var e: Enemies = r.enemies
	for k in 5:
		e.spawn("blob", Vector2(200 + k * 6, k * 5))
	_settle(e)
	r._cast("shuriken_storm", r.pool["skills"]["shuriken_storm"], "rain")
	_check(r.zones.size() == 1 and String(r.zones[0]["kind"]) == "rain", "a rain zone over the crowd")
	_check(Vector2(r.zones[0]["pos"]).distance_to(Vector2(212, 10)) < 40.0, "it is on the crowd, at %s" % r.zones[0]["pos"])
	for i in 60:
		r.step_zones(1.0 / 60.0)
		r._step_fx(1.0 / 60.0)
	var hurt := 0
	for i in e.count:
		if e.hp[i] < 100.0:
			hurt += 1
	_check(hurt >= 3, "the rain cuts most of the crowd in 1 s, hurt %d" % hurt)
	_check(r.zones.size() == 1, "still raining after 1 s")
	for i in 120:
		r.step_zones(1.0 / 60.0)
	_check(r.zones.is_empty(), "it stops after its time")
	r.free()


## Bom nổ (user 2026-12-03, "ném vòng cung + nổ to"): the bomb flies in an arc, lands, fizzes, and only then blows.
func test_bomb_is_lobbed_and_blows_after_landing() -> void:
	var r := _run("assassin", {"bomb": 1})
	var e: Enemies = r.enemies
	for k in 3:
		e.spawn("blob", Vector2(200 + k * 8, k * 6))
	_settle(e)
	r._cast("bomb", r.pool["skills"]["bomb"], "crowd")
	_check(r._lobs.size() == 1, "a bomb is in the air, lobs %d" % r._lobs.size())
	for i in 30:   # 0.5 s: it lands, the fuse still burning
		r._step_lobs(1.0 / 60.0)
		r._step_fx(1.0 / 60.0)
	_check(is_equal_approx(e.hp[0], 100.0), "no damage before it blows, hp=%s" % e.hp[0])
	for i in 40:
		r._step_lobs(1.0 / 60.0)
		r._step_fx(1.0 / 60.0)
	_check(r._lobs.is_empty() and e.hp[0] < 100.0, "it blows on the crowd, hp=%s" % e.hp[0])
	r.free()


## Phát tên xuyên trời (user 2026-12-03, "vệt lửa dưới đất… hừng hực… mượt mà"): a continuous line of fire is left on
## the ground along the path (patches close enough to overlap), and it burns out after its time.
func test_sky_arrow_leaves_a_continuous_fire_line_on_the_ground() -> void:
	var r := _run("archer", {"charged_shot": 1})
	r.enemies.spawn("blob", Vector2(300, 0))
	_settle(r.enemies)
	r._cast("charged_shot", r.pool["skills"]["charged_shot"], "beam")
	for i in 90:
		r._step_beams(1.0 / 60.0)
	var fire: Array = r.zones.filter(func(z: Dictionary) -> bool: return String(z["kind"]) == "burn")
	_check(fire.size() >= 20, "fire patches along the path, got %d" % fire.size())
	if fire.size() >= 2:
		var gap := Vector2(fire[0]["pos"]).distance_to(Vector2(fire[1]["pos"]))
		_check(gap < float(fire[0]["r"]), "they overlap into one line (gap %.0f < r %.0f)" % [gap, fire[0]["r"]])
	for i in 200:
		r.step_zones(1.0 / 60.0)
	_check(r.zones.filter(func(z: Dictionary) -> bool: return String(z["kind"]) == "burn").is_empty(), "it burns out")
	r.free()


## Phát tên xuyên trời (user 2026-12-03, "hừng hực giống như thiên thạch"): the blazing arrow sets what it hits on fire.
func test_sky_arrow_sets_what_it_hits_on_fire() -> void:
	var r := _run("archer", {"charged_shot": 1})
	var e: Enemies = r.enemies
	var hc: Vector2 = r.player_pos + r._hit_center
	e.spawn("blob", Vector2.ZERO)
	e.pos[0] = hc + Vector2(200, 0) - (e.center_of(0) - e.pos[0])
	e.hp[0] = 5000.0   # it must live through the hit to burn
	e.hp_cap[0] = 5000.0
	_settle(e)
	r._cast("charged_shot", r.pool["skills"]["charged_shot"], "beam")
	for i in 90:
		r._step_beams(1.0 / 60.0)
	_check(e.statuses_of(0).has("burn"), "it burns, statuses %s" % [e.statuses_of(0)])
	r.free()


## Mìn nổ (user 2026-12-03): a mine lies on the field for good until a monster steps on it; at trap_max no new
## mine is laid (the old ones are not cleared).
func test_land_mine_stays_until_stepped_on() -> void:
	var r := _run("archer", {"land_mine": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(600, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["land_mine"]
	r._cast("land_mine", ts, "trap")
	for i in 60 * 30:   # 30 s with nothing on it
		r._step_traps(1.0 / 60.0)
	_check(r._traps.size() == 1, "still armed after 30 s, traps %d" % r._traps.size())
	var first: Vector2 = r._traps[0]["pos"]
	for k in int(ts.get("trap_max", 5)) + 2:
		r._cast("land_mine", ts, "trap")
	_check(r._traps.size() == int(ts.get("trap_max", 5)), "capped at trap_max, got %d" % r._traps.size())
	_check(Vector2(r._traps[0]["pos"]) == first, "the first mine was not cleared to make room")
	r.free()


## design/rogue-kits.md, Đánh dấu: the cast marks the monster with the most hp in reach and sets the bonus by level.
func test_hunter_mark_picks_the_toughest_monster() -> void:
	var r := _run("archer", {"hunter_mark": 5})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(60, 0))
	e.spawn("blob", Vector2(160, 40))
	_settle(e)
	e.hp[1] = 300.0
	r._cast("hunter_mark", r.pool["skills"]["hunter_mark"], "mark")
	_check(e.mark_uid == e.uid[1], "the toughest monster is marked")
	_check(is_equal_approx(e.mark_mul, 0.5), "level 5: +50%%, got %s" % e.mark_mul)
	r.free()


## Phát tên xuyên trời (user 2026-12-03, replaces Tên tích lực's bigger arrow): the archer draws for "charge" s
## (nothing is hit yet), then one long line hits every monster on it once, near or far, and misses one off the line.
func test_sky_arrow_draws_then_hits_the_whole_line_once() -> void:
	var r := _run("archer", {"charged_shot": 1})
	var e: Enemies = r.enemies
	var hc: Vector2 = r.player_pos + r._hit_center   # the shot leaves from the hero's body
	for p: Vector2 in [Vector2(80, 0), Vector2(300, 0), Vector2(200, 120)]:   # the last one off the line
		e.spawn("blob", Vector2.ZERO)
		var i := e.count - 1
		e.pos[i] = hc + p - (e.center_of(i) - e.pos[i])
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["charged_shot"]
	r._cast("charged_shot", ts, "beam")
	for i in 30:   # 0.5 s: still drawing
		r._step_beams(1.0 / 60.0)
	_check(is_equal_approx(e.hp[0], 100.0), "nothing is hit while the archer draws, hp=%s" % e.hp[0])
	for i in 45:   # the arrow flies out (1500 px/s): past the far one within 0.45 s
		r._step_beams(1.0 / 60.0)
	_check(e.hp[0] < 100.0 and e.hp[1] < 100.0, "the near and the far monster on the line are hit: %s, %s" % [e.hp[0], e.hp[1]])
	_check(is_equal_approx(e.hp[2], 100.0), "the one off the line is not, hp=%s" % e.hp[2])
	_check(is_equal_approx(100.0 - e.hp[0], 100.0 - e.hp[1]), "each is hit once (same damage near and far)")
	r.free()


## design/rogue-kits.md, Lưới: the rolled net flies to a monster and bursts open, stunning every monster under it.
func test_net_shot_bursts_and_stuns_the_crowd() -> void:
	var r := _run("archer", {"net_shot": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(120, 0))
	e.spawn("blob", Vector2(135, 12))
	_settle(e)
	r._cast("net_shot", r.pool["skills"]["net_shot"], "projectile")
	_run_fx(r)
	for i in 2:
		_check(e.statuses_of(i).has("stun"), "monster %d is caught in the net, statuses %s" % [i, e.statuses_of(i)])
	r.free()


## design/rogue-kits.md, Độc vụ: the splash leaves a poison pool; a monster standing in it is corroded and slowed
## each tick until the pool dries up.
func test_poison_pool_corrodes_what_stands_in_it() -> void:
	var r := _run("assassin", {"poison_cloud": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(120, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["poison_cloud"]
	r._cast("poison_cloud", ts, "crowd")
	for i in 90:
		r._step_fx(1.0 / 60.0)
		r.step_zones(1.0 / 60.0)
	_check(r.zones.size() == 1 and String(r.zones[0]["kind"]) == "poison", "a poison pool lies there, zones %d" % r.zones.size())
	_check(e.statuses_of(0).has("corrode"), "the monster in it is corroded, statuses %s" % [e.statuses_of(0)])
	_check(e.statuses_of(0).has("slow"), "and slowed")
	_check(e.statuses_of(0).has("poison"), "and poisoned (user 2026-12-02), statuses %s" % [e.statuses_of(0)])
	var before: float = e.hp[0]
	for i in 60:
		e._step_status(0, 1.0 / 60.0)
	_check(e.hp[0] < before, "the poison takes hp over time: %s -> %s" % [before, e.hp[0]])
	r.free()


## Bom khói (user 2026-12-02): the cloud stays where it was thrown for seconds, spreads out little by little and
## confuses (Rối loạn: walks off a random way) what stands in it; no slow, no stun.
func test_smoke_lingers_spreads_and_confuses_without_slow_or_stun() -> void:
	var r := _run("assassin", {"smoke_bomb": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", r.player_pos + Vector2(20, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["smoke_bomb"]
	r._cast("smoke_bomb", ts, "self")
	r._delayed.map(func(d: Dictionary) -> float: d["t"] = 0.0; return 0.0)   # the bomb goes off now
	r._skills(0.0)
	var smoke: Array = r.zones.filter(func(z: Dictionary) -> bool: return String(z["kind"]) == "smoke")
	_check(smoke.size() == 1, "a smoke cloud is left, zones %d" % r.zones.size())
	if smoke.is_empty():
		r.free()
		return
	var z: Dictionary = smoke[0]
	var zd: Dictionary = ts["zone"]
	var r_max := float(z["r_max"])
	# user 2026-12-09: it starts as the ring the burst leaves (grow_from of full size) and spreads fast (spread s)
	_check(absf(float(z["r"]) - r_max * float(zd["grow_from"])) < 0.5, "it starts at grow_from: r %s of %s" % [z["r"], r_max])
	for i in 45:
		r._step_fx(1.0 / 60.0)
		r.step_zones(1.0 / 60.0)
	_check(e.statuses_of(0).has("confuse"), "the monster in it is confused, statuses %s" % [e.statuses_of(0)])
	_check(not e.statuses_of(0).has("slow") and not e.statuses_of(0).has("stun"), "not slowed or stunned: %s" % [e.statuses_of(0)])
	for i in int(float(zd["spread"]) * 60.0) + 30:
		r.step_zones(1.0 / 60.0)
	_check(absf(float(z["r"]) - r_max) < 0.5, "it spreads to full size within spread s: r %s of %s" % [z["r"], r_max])
	for i in 120:   # 5 s in all
		r.step_zones(1.0 / 60.0)
	_check(r.zones.has(z), "still there after 5 s")
	r.free()


## Rối loạn: a confused monster walks its own random way, not at the hero.
func test_confused_monster_walks_away_from_its_chase() -> void:
	var e := _flat()
	e.spawn("blob", Vector2(100, 0))
	e.apply_status(0, "confuse", {"time": 2.0}, 0.0, "smoke_bomb")
	var d: Vector2 = e.confuse_dir[0]
	var p0: Vector2 = e.pos[0]
	for i in 30:
		e.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO)
	var moved: Vector2 = e.pos[0] - p0
	_check(moved.length() > 1.0 and moved.normalized().dot(d) > 0.9, "it walks its confused way %s, moved %s" % [d, moved])


## Dây thép (user 2026-12-02, "bẫy dây giăng"): the wire stays strung across the crowd's way and cuts a monster
## touching it again after rehit s; it snaps after its cuts.
func test_wire_stays_and_cuts_what_touches_it_until_it_snaps() -> void:
	var r := _run("assassin", {"wire_trap": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(150, 0))
	_settle(e)
	var ts: Dictionary = r.pool["skills"]["wire_trap"]
	r._cast("wire_trap", ts, "wire")
	_check(r._wires.size() == 1, "one wire strung, wires %d" % r._wires.size())
	var w: Dictionary = r._wires[0]
	var mid: Vector2 = (w["a"] + w["b"]) * 0.5
	e.pos[0] = mid - (e.center_of(0) - e.pos[0])   # the monster walks onto the wire
	e.step(0.0001, mid + Vector2(0, 400), mid + Vector2(0, 400))   # rebuild the hash where it now stands
	var hp0: float = e.hp[0]
	for i in 30:   # 0.5 s: armed after the stakes go in, one cut
		r._step_wires(1.0 / 60.0)
	_check(e.hp[0] < hp0, "it is cut, hp %s -> %s" % [hp0, e.hp[0]])
	var hp1: float = e.hp[0]
	for i in 6:
		r._step_wires(1.0 / 60.0)
	_check(is_equal_approx(e.hp[0], hp1), "not again at once (rehit), hp %s" % e.hp[0])
	for i in 600:
		r._step_wires(1.0 / 60.0)
	_check(r._wires.is_empty(), "it snaps after its cuts or its life")
	r.free()


## design/rogue-kits.md, Ám kích: the assassin steps through the shadows to just behind the nearest monster and cuts.
func test_shadow_strike_blinks_behind_the_target() -> void:
	var r := _run("assassin", {"shadow_strike": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(150, 0))
	_settle(e)
	r._cast("shadow_strike", r.pool["skills"]["shadow_strike"], "nearest")
	var at: Vector2 = r.player_pos + r._hit_center
	_check(at.x > 150.0 and at.x < 200.0, "the hero lands just past the monster, at %s" % at)
	_run_fx(r)
	_check(e.hp[0] < 100.0, "and cuts it, hp=%s" % e.hp[0])
	r.free()


## Regression 2026-11-26: a shot's blast was drawn at the shot's scale, which already carries the shot's px_scale, so
## _add_fx applied px_scale twice and every blast (Cầu lửa, Giáo sấm, Lưới) came out at half size.
func test_a_blast_is_drawn_at_the_skill_scale_not_half() -> void:
	var r := _run("mage", {"fireball": 1})
	var e: Enemies = r.enemies
	e.spawn("blob", Vector2(120, 0))
	_settle(e)
	r._cast("fireball", r.pool["skills"]["fireball"], "projectile")
	var shot_scale := float(r._fx[0]["scale"])   # skill scale x the fireball's px_scale (0.5)
	var blast := {}
	for i in 120:
		r._step_fx(1.0 / 60.0)
		for f: Dictionary in r._fx:
			if not f.has("shot"):
				blast = f
		if not blast.is_empty():
			break
	_check(not blast.is_empty(), "the fireball bursts")
	if not blast.is_empty():
		_check(is_equal_approx(float(blast["scale"]), shot_scale), "the blast (px_scale 0.5 too) matches the shot's scale %s, got %s" % [shot_scale, blast["scale"]])
	r.free()
