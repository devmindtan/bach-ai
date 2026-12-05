extends RefCounted
## User 2026-12-05: "tỉ lệ rơi rương của quái tinh anh cần điều chỉnh lại thành 15%" (it was every elite). Săn tinh
## anh keeps its sure chest: that one is the challenge's reward (challenge_events.gd "done"), not the kill's.

var failures: Array[String] = []


func test_elite_chest_chance_is_15_percent_from_data() -> void:
	var cfg := GameData.load_json("res://assets/data/run_config.json")
	var chance := float(cfg.get("elite", {}).get("chest_chance", -1.0))
	if not is_equal_approx(chance, 0.15):
		failures.append("run_config elite.chest_chance = %s, want 0.15" % chance)
	if KillDrops.elite_chest(0.10, 0.15) != true or KillDrops.elite_chest(0.20, 0.15) != false:
		failures.append("elite_chest(roll, 0.15) must drop below 0.15 only")


func test_hunt_challenge_still_gives_a_sure_chest() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/world/challenge_events.gd")
	if not "run._drop_chest(run.player_pos" in src:
		failures.append("Săn tinh anh lost its sure chest")
