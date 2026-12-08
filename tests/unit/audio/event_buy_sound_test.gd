extends RefCounted
## Sound audit 2026-12-08: every map event deal played "chest", also a ware paid in gold. Paying gold sounds like
## every other purchase in the game ("buy"); a free gift or an altar deal keeps "chest".

var failures: Array[String] = []


func test_paid_ware_sounds_like_a_purchase() -> void:
	var scr: GDScript = load("res://src/run/world/map_events.gd")
	if scr.deal_sound({"cost_gold": 30, "buff": "haste"}) != "buy":
		failures.append("a ware paid in gold does not play buy")
	if scr.deal_sound({"cost_hp": 0.25, "gold": 60}) != "chest":
		failures.append("an altar deal does not play chest")
	if scr.deal_sound({"cost_gold": 0, "chest": true}) != "chest":
		failures.append("a free ware does not play chest")
