extends RefCounted
## The former item specials, now cards (user 2026-11-20), in a run: timed
## pulse / chain shock / shield / cooldown reset, Phản chấn on a hit taken, and
## the one-time revive.

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _run() -> Node:
	var r: Node = Run.new()
	var classes := GameData.load_json("res://assets/data/classes.json")
	r.class_data = classes["knight"]
	r.pool = GameData.load_json("res://assets/data/upgrades_knight.json")
	r.base_stats = classes["knight"]["stats"]
	r.levels = {"blade_arc": 1}
	var items := GameData.load_json("res://assets/data/items.json")
	r.buffs = Buffs.new(items.get("buffs", {}), {}, 1)
	r._buff_defs = items.get("buffs", {})
	r.profile = Profile.new(items["equipment"])
	var monsters := {"blob": {"sprite": "blob", "behaviour": "chase", "hp": 1000.0, "damage": 1.0, "speed": 0.0, "xp": 1.0, "scale": 2}}
	var blob := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	r.enemies = Enemies.new(monsters, {"max_enemies": 20, "separation": {"push": 0.0}}, {"blob": blob}, 1)
	r.sheets["stone-ward-break"] = SpriteSheet.load_dir("res://assets/sprites/custom/stone-ward-break", "stone-ward-break")
	r.sheets["retaliate-shock"] = SpriteSheet.load_dir("res://assets/sprites/custom/retaliate-shock", "retaliate-shock")
	r.sheets["ward-heal"] = SpriteSheet.load_dir("res://assets/sprites/custom/ward-heal", "ward-heal")
	r._recompute_stats()
	r.hp = float(r.stats["max_hp"])
	return r


func _spawn(r: Node, points: Array) -> void:
	for p: Vector2 in points:
		r.enemies.spawn("blob", p)
	r.enemies.step(0.0001, Vector2(0, 900), Vector2(0, 900))


## The special that item [param id] used to carry, now a card (user 2026-11-20; from_item marks it).
func _special(id: String) -> Dictionary:
	for cls in ["knight", "mage", "archer", "assassin"]:
		for u: Dictionary in GameData.load_json("res://assets/data/upgrades_%s.json" % cls)["upgrades"]:
			if String(u.get("from_item", "")) == id or String(u.get("id", "")) == id:   # item id, or the card id
				var sp: Dictionary = u["special"].duplicate()
				sp["item"] = String(u["id"])
				return sp
	return {}


func test_pulse_fires_every_n_seconds_around_the_hero() -> void:
	var r := _run()
	_spawn(r, [Vector2(60, 0), Vector2(500, 0)])
	var sp := _special("sp_aegis_blade")
	r.set_specials([sp])
	r.step_specials(float(sp["every"]) - 0.1)
	_check(is_equal_approx(r.enemies.hp[0], 1000.0), "not yet")
	r.step_specials(0.2)
	_check(r.enemies.hp[0] < 1000.0, "near monster hit, hp %s" % r.enemies.hp[0])
	_check(is_equal_approx(r.enemies.hp[1], 1000.0), "far monster untouched")
	_check(r.damage_report()[0]["name"] == String(sp["name"]), "damage report names the special, got %s" % r.damage_report()[0]["name"])
	r.free()


func test_chain_shock_hits_the_nearest_ones() -> void:
	var r := _run()
	_spawn(r, [Vector2(40, 0), Vector2(80, 0), Vector2(600, 0)])
	var sp := _special("sp_star_hat")
	sp["count"] = 2
	r.trigger_special(sp)
	_check(r.enemies.hp[0] < 1000.0 and r.enemies.hp[1] < 1000.0, "two nearest hit")
	_check(is_equal_approx(r.enemies.hp[2], 1000.0), "the far one is not")
	r.free()


func test_shield_grants_phantom_armour() -> void:
	var r := _run()
	r.trigger_special(_special("sp_aegis_helm"))
	_check(r.buffs.is_active("phantom_ward"), "Khiên ảo active")
	_check(float(r.stats.get("armor", 0.0)) >= 12.0, "the ward adds 12 armour to every hit")
	_check(not r.buffs.invulnerable(), "the item ward is not the pickup's full immunity")
	r.free()


func test_reset_cd_readies_every_skill() -> void:
	var r := _run()
	r._blade_cd = 3.0
	r._tier_cd["earth_strike"] = 4.0
	r._dash_cd = 2.0
	r.trigger_special(_special("sp_star_staff"))
	_check(r._blade_cd <= 0.0 and float(r._tier_cd["earth_strike"]) <= 0.0 and r._dash_cd <= 0.0, "all cooldowns ready")
	r.free()


func test_retaliate_on_hit_with_a_cooldown() -> void:
	var r := _run()
	_spawn(r, [Vector2(50, 0)])
	r.set_specials([_special("sp_aegis_chest")])
	r._take_hit(5.0)
	var after_first: float = r.enemies.hp[0]
	_check(after_first < 1000.0, "the hit sends a shockwave")
	r._take_hit(5.0)
	_check(is_equal_approx(r.enemies.hp[0], after_first), "on cooldown: no second wave")
	r.step_specials(2.5)
	r._take_hit(5.0)
	_check(r.enemies.hp[0] < after_first, "after the cooldown it fires again")
	r.free()


## user 2026-12-02: at 1.5 s the shock felt slow (the damage lands at once): visible, but under a second.
func test_retaliate_uses_a_quick_visible_shockwave() -> void:
	var r := _run()
	r.set_specials([_special("sp_aegis_chest")])
	r._take_hit(5.0)
	_check(not r._fx.is_empty() and String(r._fx[0]["anim"]) == "shock", "its own shockwave sprite")
	var life := float(r._fx[0]["life"])
	_check(life >= 0.8, "the wave lasts long enough to see")
	_check(life <= 1.0, "the wave is not slow (%.2f s)" % life)
	r.free()


## Khiên chấn (user 2026-12-02): stores the damage the hero takes and bursts each time it reaches 10% of max hp;
## no cooldown (two full charges in a row burst twice).
func test_shield_slam_bursts_when_the_damage_taken_reaches_a_tenth_of_max_hp() -> void:
	var r := _run()
	r.levels = {"shield_orbit": 1}
	var tenth := float(r.stats["max_hp"]) * 0.1
	r._retaliate(tenth * 0.6)
	_check(r._delayed.is_empty(), "60%% of the charge: no burst yet")
	_check(absf(r.charge_state("shield_orbit") - 0.6) < 0.01, "the HUD reads 60%% charged, got %.2f" % r.charge_state("shield_orbit"))
	r._retaliate(tenth * 0.6)
	_check(r._delayed.size() == 1, "charge reached: one burst, delayed %d" % r._delayed.size())
	r._retaliate(tenth)
	_check(r._delayed.size() == 2, "another full charge at once bursts again (no cooldown), delayed %d" % r._delayed.size())
	r.free()


## Khiên chấn (user 2026-12-03): a higher level needs less of max hp stored (10% at level 1, 6% at level 5).
func test_shield_slam_needs_less_charge_at_higher_levels() -> void:
	var r := _run()
	r.levels = {"shield_orbit": 1}
	var low: float = r.charge_need("shield_orbit")
	r.levels = {"shield_orbit": 5}
	var high: float = r.charge_need("shield_orbit")
	_check(is_equal_approx(low, float(r.stats["max_hp"]) * 0.10), "level 1: 10%% of max hp, got %s" % low)
	_check(is_equal_approx(high, float(r.stats["max_hp"]) * 0.06), "level 5: 6%% of max hp, got %s" % high)
	r.free()


func test_item_revive_once_per_run() -> void:
	var r := _run()
	_check(not r.try_item_revive(), "no item: no revive")
	r.set_specials([_special("sp_star_robe")])
	r.hp = -2.0
	_check(r.try_item_revive(), "revives")
	_check(is_equal_approx(r.hp, float(r.stats["max_hp"]) * 0.5), "with 50%% hp, got %s" % r.hp)
	r.hp = 0.0
	_check(not r.try_item_revive(), "only once")
	r.free()


func test_low_hp_shield_once_per_cooldown() -> void:
	var r := _run()
	r.set_specials([_special("sp_aegis_greaves")])
	r.step_specials(0.1)
	_check(not r.buffs.is_active("stone_ward"), "full hp: nothing")
	r.hp = float(r.stats["max_hp"]) * 0.2
	r.step_specials(0.1)
	_check(r.buffs.is_active("stone_ward") and r._ward_charges == 1, "low hp: one-hit ward")
	r.free()


func test_ward_breaks_after_one_hit() -> void:
	var r := _run()
	r.set_specials([_special("sp_aegis_greaves")])
	r.hp = float(r.stats["max_hp"]) * 0.2
	r.step_specials(0.1)
	_check(r._ward_charges == 1, "ward ready")
	_check(r._spend_ward(), "the first hit is blocked")
	_check(r._ward_charges == 0 and not r.buffs.is_active("stone_ward"), "the ward is spent")
	_check(not r._fx.is_empty() and String(r._fx[0]["anim"]) == "break", "the shell shatters")
	_check(not r._spend_ward(), "a second hit gets through")
	r.free()


func test_kill_proc_heals_every_n_kills() -> void:
	var r := _run()
	var sp := _special("sp_aegis_gauntlets")
	r.set_specials([sp])
	r.hp = 10.0
	r.count_special_kills(int(sp["every_kills"]) - 1)
	_check(is_equal_approx(r.hp, 10.0), "not yet")
	r.count_special_kills(1)
	_check(r.hp > 10.0, "healed at the Nth kill, hp %s" % r.hp)
	_check(not r._fx.is_empty() and String(r._fx[0]["anim"]) == "cast", "the proc has its own heal burst")
	r.free()


func test_war_cry_stuns_near_monsters() -> void:
	var r := _run()
	_spawn(r, [Vector2(40, 0), Vector2(600, 0)])
	r.trigger_special(_special("sp_aegis_boots"))
	_check(r.enemies.statuses_of(0).has("stun") and not r.enemies.statuses_of(1).has("stun"), "Chiến hống stuns only the near monster")
	r.free()


func test_snipe_hits_the_farthest_and_assassinate_the_toughest() -> void:
	var r := _run()
	_spawn(r, [Vector2(40, 0), Vector2(300, 0)])
	var hp0: float = r.enemies.hp[0]
	var hp1: float = r.enemies.hp[1]
	var sp := _special("sp_ranger_hood")
	sp["count"] = 1
	r.trigger_special(sp)
	_check(r.enemies.hp[1] < hp1 and is_equal_approx(r.enemies.hp[0], hp0), "Bắn tỉa hits the far monster only")
	r.free()


func test_corrode_aura_and_reaction_boost() -> void:
	var r := _run()
	_spawn(r, [Vector2(40, 0)])
	r.trigger_special(_special("sp_shade_cloak"))
	_check(r.enemies.statuses_of(0).has("corrode"), "Màn đêm corrodes")
	r.set_specials([_special("sp_star_shoes")])
	_check(r.enemies.reaction_mul > 1.5, "Lưu tinh boosts reactions")
	r.free()


func test_burn_aura_and_freeze_nova_put_statuses() -> void:
	var r := _run()
	_spawn(r, [Vector2(40, 0), Vector2(500, 0)])
	r.trigger_special(_special("sp_star_pants"))
	r.trigger_special(_special("sp_star_bracer"))
	var near: Array = r.enemies.statuses_of(0)
	_check(near.has("burn") and near.has("freeze"), "near monster burns and freezes, got %s" % [near])
	_check(r.enemies.statuses_of(1).is_empty(), "far one untouched")
	r.free()


func test_special_card_is_one_level_at_its_full_strength() -> void:
	# user 2026-11-20: special cards are milestone rewards with no levels, at the old level-3 numbers
	var r := _run()
	r.levels["sp_aegis_blade"] = 1
	var one: Dictionary = r.card_specials()[0]
	var total := float(one["damage_mul"]) * float(one.get("spin", 1.0)) / float(one.get("beat", 1.0))
	_check(total >= 3.0 and float(one["every"]) < 5.0,   # 2026-12-06: 60% every 0.5 s over a 3 s spin
		"Thánh kiếm deals >= 300%% per spin every 4.56 s, got %s" % [one])
	_check(String(one["item"]) == "sp_aegis_blade", "the card is the damage source")
	r.free()


func test_still_stance_puts_the_ward_on() -> void:
	var r := _run()
	r.set_specials([_special("sp_ranger_cloak")])
	r.still_t = 0.5
	r.step_specials(0.1)
	_check(r.buffs.active.is_empty(), "Áo lá waits while the hero has not stood long")
	r.still_t = 2.0
	r.step_specials(0.1)
	_check(not r.buffs.active.is_empty(), "Áo lá wards after standing still")
	r.free()


func test_volley_and_assassinate_hit_monsters() -> void:
	var r := _run()
	_spawn(r, [Vector2(60, 0), Vector2(120, 40)])
	var hp0: float = r.enemies.hp[0]
	r.trigger_special(_special("sp_ranger_ring"))
	_check(r.enemies.hp[0] < hp0, "Mưa tên hits the monsters in range")
	r.enemies.hp[1] = r.enemies.hp[0] + 50.0
	var hp1: float = r.enemies.hp[1]
	hp0 = r.enemies.hp[0]
	r.trigger_special(_special("sp_shade_hood"))
	_check(r.enemies.hp[1] < hp1 and is_equal_approx(r.enemies.hp[0], hp0), "Ám sát cuts only the toughest monster")
	r.free()


func test_dash_procs_haste_and_cooldown_reset() -> void:
	var r := _run()
	r.levels["dash"] = 1
	r._tier_cd["blade_arc"] = 5.0
	r.set_specials([_special("sp_shade_boots"), _special("sp_shade_dagger")])
	_check(r.try_dash(), "the dash goes")
	_check(not r.buffs.active.is_empty(), "Bước ảnh: haste after a dash")
	_check(float(r._tier_cd["blade_arc"]) <= 0.0, "Ảnh tốc: cooldowns reset after a dash")
	r.free()


## Regression (2026-12-01): in a real run the step reads the crit list before the skills land their hits, and the
## damage numbers drain it at the end of the step, so Vòng dao never fired. The crits are read where they drain.
func test_crit_burst_fires_where_the_hits_drain() -> void:
	var r := _run()
	_spawn(r, [Vector2(40, 0), Vector2(60, 10)])
	r.set_specials([_special("sp_shade_ring")])
	var hp1: float = r.enemies.hp[1]
	r.enemies.hit_pos.append(r.enemies.pos[0])
	r.enemies.hit_val.append(10.0)
	r.enemies.hit_crit.append(1)
	r.enemies.hit_tag.append(0)
	r.enemies.hit_src.append("throw_knife")
	r._step_damage_numbers(0.016)
	_check(r.enemies.hp[1] < hp1, "Vòng dao bursts from a crit that drains with the damage numbers")
	r.free()
