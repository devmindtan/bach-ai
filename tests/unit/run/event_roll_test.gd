extends RefCounted
## User 2026-12-05: a run's events are rolled, kinds and times, from the region's pool (stages.json regions[].events)
## with run_config.json events.roll {count [min, max], from, to, gap}. Same seed, same roll (--seed shots stay stable).

const Run := preload("res://src/run/run.gd")
var failures: Array[String] = []
const POOL := [{"kind": "ring"}, {"kind": "collect"}, {"kind": "hunt"}, {"kind": "tornado"}]
const ROLL := {"count": [2, 3], "from": 40.0, "to": 260.0, "gap": 40.0}


func _roll(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return Run.roll_events(POOL, ROLL, rng)


func test_a_roll_keeps_to_the_count_window_gap_and_distinct_kinds() -> void:
	for s in 50:
		var got := _roll(s)
		if got.size() < 2 or got.size() > 3:
			failures.append("seed %d: %d events" % [s, got.size()])
		var kinds := {}
		var last := -1000.0
		for e: Array in got:
			kinds[e[1]] = true
			if e[0] < 40.0 or e[0] > 260.0 or e[0] - last < 40.0:
				failures.append("seed %d: bad time in %s" % [s, got])
			last = e[0]
		if kinds.size() != got.size():
			failures.append("seed %d: a kind twice %s" % [s, got])


func test_same_seed_same_roll_and_seeds_differ() -> void:
	if _roll(7) != _roll(7):
		failures.append("seed 7 rolled two ways")
	var seen := {}
	for s in 20:
		seen[str(_roll(s))] = true
	if seen.size() < 10:
		failures.append("only %d different rolls in 20 seeds" % seen.size())


func test_every_region_pool_and_the_roll_config_exist() -> void:
	var roll: Dictionary = GameData.load_json("res://assets/data/run_config.json")["events"].get("roll", {})
	if roll.is_empty():
		failures.append("run_config events.roll missing")
	for r: Dictionary in GameData.load_json("res://assets/data/stages.json")["regions"]:
		for e: Dictionary in r.get("events", []):
			if e.has("t"):
				failures.append("%s: %s still has a fixed time" % [r["name"], e["kind"]])
