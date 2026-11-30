extends RefCounted
## Map events (run_config "map_events", user 2026-11-30): every offer is free or a trade with a reward, and the
## two kinds have their sprites.

var failures: Array[String] = []


func test_offers_are_free_or_trades_with_a_reward() -> void:
	var me: Dictionary = GameData.load_json("res://assets/data/run_config.json").get("map_events", {})
	var kinds: Dictionary = me.get("kinds", {})
	if not kinds.has("altar") or not kinds.has("cart"):
		failures.append("both the altar and the cart: %s" % kinds.keys())
	var free := 0
	for k: String in kinds:
		if not FileAccess.file_exists("res://assets/sprites/custom/%s/%s.json" % [kinds[k]["sprite"], kinds[k]["sprite"]]):
			failures.append("%s sprite missing" % k)
		for o: Dictionary in kinds[k].get("offers", []) + kinds[k].get("wares", []):
			var reward := false
			for r in ["buff", "skill_levels", "skill_levels_all", "rerolls", "heal", "gold", "chest"]:
				reward = reward or o.has(r)
			if not reward:
				failures.append("%s.%s gives nothing" % [k, o.get("id")])
			if not (o.has("cost_hp") or o.has("cost_gold")):
				free += 1
	if free == 0:
		failures.append("no free offer (the user asked for free buffs too)")


func test_five_percent_roll_and_a_shop_for_the_trader() -> void:
	var me: Dictionary = GameData.load_json("res://assets/data/run_config.json").get("map_events", {})
	if not is_equal_approx(float(me.get("chance", 0.0)), 0.05):
		failures.append("chance should be 5%%, got %s" % me.get("chance"))
	var wares: Array = me.get("kinds", {}).get("cart", {}).get("wares", [])
	if wares.size() < int(me.get("shop_size", 4)):
		failures.append("the trader needs at least shop_size wares, has %d" % wares.size())
	if me.get("kinds", {}).get("altar", {}).get("offers", []).size() < 6:
		failures.append("the altar should offer a varied set (user 2026-11-30)")
