extends RefCounted
## Status reactions (statuses.json "reactions", upgrade plan A2, 2026-11-30): burn landing on a frozen monster sets
## off Tan chảy (area damage, the freeze ends); shock landing on a bleeding one sets off Dẫn điện (arcs).

var failures: Array[String] = []


func _field(n: int) -> Enemies:
	var monsters := {"blob": {"sprite": "blob", "behaviour": "chase", "hp": 1000.0, "damage": 1.0, "speed": 0.0, "xp": 1.0,
		"scale": 2}}
	var blob := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	var e := Enemies.new(monsters, {"max_enemies": 8, "separation": {"push": 0.0}}, {"blob": blob}, 1)
	e.reactions = GameData.load_json("res://assets/data/statuses.json").get("reactions", {})
	for k in n:
		e.spawn("blob", Vector2(k * 30.0, 0))
	return e


func test_burn_on_frozen_melts_hurts_around_and_ends_the_freeze() -> void:
	var e := _field(2)
	e.apply_status(0, "freeze", {"time": 1.0}, 0.0, "frost_nova")
	var before := e.hp[1]
	e.apply_status(0, "burn", {"time": 2.0, "dps_mul": 0.2}, 100.0, "fireball")
	if int(e.reactions_by.get("melt", 0)) != 1:
		failures.append("no melt: %s" % e.reactions_by)
	if e.freeze_t[0] > 0.0:
		failures.append("the freeze should end on melt")
	if not e.hp[1] < before:
		failures.append("the neighbour 30 px away took no melt damage")


func test_burn_on_a_clean_monster_does_not_melt() -> void:
	var e := _field(1)
	e.apply_status(0, "burn", {"time": 2.0, "dps_mul": 0.2}, 100.0, "fireball")
	if e.reactions_by.has("melt"):
		failures.append("melted without a freeze")


func test_shock_on_bleeding_conducts_to_neighbours() -> void:
	var e := _field(3)
	e.apply_status(0, "bleed", {"time": 2.0, "dps_mul": 0.2}, 50.0, "blade_arc")
	e.apply_status(0, "shock", {"time": 3.0, "mul": 0.4}, 100.0, "lightning")
	if int(e.reactions_by.get("conduct", 0)) != 1:
		failures.append("no conduct: %s" % e.reactions_by)


## Nổ khí độc (user 2026-12-03): burn on a poisoned monster blasts, spends its poison and poisons the neighbour;
## poison on a burning one does too; burn on a burning (unpoisoned) one does not.
func test_burn_on_poisoned_sets_off_a_toxic_blast() -> void:
	var e := _field(2)
	e.apply_status(0, "poison", {"time": 2.0, "dps_mul": 0.4}, 50.0, "poison_cloud")
	var before := e.hp[1]
	e.apply_status(0, "burn", {"time": 2.0, "dps_mul": 0.2}, 100.0, "bomb")
	if int(e.reactions_by.get("toxic_blast", 0)) != 1:
		failures.append("no toxic blast: %s" % e.reactions_by)
	if not e.hp[1] < before:
		failures.append("the neighbour took no blast damage")
	if e.poison_t[1] <= 0.0:
		failures.append("the poison did not spread to the neighbour")
	if e.poison_t[0] > 0.0:
		failures.append("the blast should spend the first monster's poison")


func test_poison_on_burning_blasts_but_burn_on_burning_does_not() -> void:
	var e := _field(2)
	e.apply_status(0, "burn", {"time": 2.0, "dps_mul": 0.2}, 100.0, "bomb")
	e.apply_status(0, "burn", {"time": 2.0, "dps_mul": 0.2}, 100.0, "bomb")
	if e.reactions_by.has("toxic_blast"):
		failures.append("burn on burn set off a toxic blast")
	e.apply_status(0, "poison", {"time": 2.0, "dps_mul": 0.4}, 50.0, "poison_cloud")
	if int(e.reactions_by.get("toxic_blast", 0)) != 1:
		failures.append("poison on a burning monster set off no toxic blast: %s" % e.reactions_by)
