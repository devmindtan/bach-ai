extends RefCounted
## User 2026-12-05: "các cục đá cần làm cho nó có hình dạng tự do không bị giống nhau". obstacle-rock has a
## "variants" animation (8 rocks, Sprite Lab); each solid gets its variant from its position, so a stage keeps its
## layout (no extra rng draws) and its rocks differ.

var failures: Array[String] = []


func test_rocks_of_a_stage_use_many_variants() -> void:
	var o := Obstacles.new({"solid": [{"sprite": "obstacle-rock", "radius": 13.0, "count": 45}], "spacing": 110.0}, 1600.0, 7)
	var seen := {}
	for s: Dictionary in o.solids:
		seen[int(s.get("v", -1)) % 8] = true
	if seen.size() < 6:
		failures.append("45 rocks use only %d of 8 shapes" % seen.size())
	var sh := SpriteSheet.load_dir("res://assets/sprites/custom/obstacle-rock", "obstacle-rock")
	if sh == null or not sh.has_animation("variants"):
		failures.append("obstacle-rock has no variants animation in the game")
