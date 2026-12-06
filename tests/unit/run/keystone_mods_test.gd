extends RefCounted
## Plan E1 (design/keystones-e1.md, user 2026-12-06 "làm hết danh sách"): every epic / legendary skill keeps one
## shared keystone and gets one of its own (echo, pull, execute, death burst, around hero, heal, or its numbers).

var failures: Array[String] = []

const OWN := ["echo", "pull", "execute", "death_burst", "around_hero", "heal_cast"]
const LIST := ["whirlwind", "ground_slam", "holy_column", "judgement", "earthquake", "solar_ray", "god_hammer",
	"frost_nova", "thunder_javelin", "meteor", "fire_wall", "black_hole", "void_orb", "blizzard", "storm", "land_mine",
	"thunder_arrow", "arrow_rain", "hawk", "flurry", "death_sigil", "shadow_crow", "blade_ring", "shadow_strike", "poison_cloud"]


func test_each_listed_skill_has_its_own_keystone() -> void:
	var cards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/card_trees.json"))["cards"]
	for sid: String in LIST:
		var own := false
		for n: Dictionary in cards[sid]["nodes"]:
			if not n.get("keystone", false):
				continue
			for k: String in n.get("mods", {}):
				own = own or k in OWN
			if sid == "hawk" and String(n.get("name", "")) == "Đàn ưng":
				own = true
			if n.get("mods", {}).has("leech") and sid in ["frost_nova", "black_hole", "blizzard"]:
				failures.append("%s still has Hút máu" % sid)
		if not own:
			failures.append("%s has no keystone of its own" % sid)


func test_pull_stops_short_and_never_overshoots() -> void:
	var p := KeystoneMods.pull_to(Vector2(100, 0), Vector2.ZERO, 40.0, 20.0)
	if not p.is_equal_approx(Vector2(60, 0)):
		failures.append("pull 40 px from 100: %s" % p)
	p = KeystoneMods.pull_to(Vector2(30, 0), Vector2.ZERO, 40.0, 20.0)
	if not p.is_equal_approx(Vector2(20, 0)):
		failures.append("pull stops 20 px short: %s" % p)


func test_ring_spots_are_round_the_hero() -> void:
	var r := KeystoneMods.ring(Vector2(10, 10), 4, 90.0, 0.0)
	if r.size() != 4:
		failures.append("ring of 4 gives %d" % r.size())
	for q in r:
		if not is_equal_approx(q.distance_to(Vector2(10, 10)), 90.0):
			failures.append("ring spot off the circle: %s" % q)
