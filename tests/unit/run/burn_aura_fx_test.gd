extends RefCounted
## Hoả y (user 2026-11-25): it only sets monsters on fire. The flame ring spinning round the hero took too much
## room; there is no ring now, the burning monsters show it (status-burn on each).

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_no_flame_ring_round_the_hero() -> void:
	var r: Node = Run.new()
	var classes := GameData.load_json("res://assets/data/classes.json")
	r.class_data = classes["mage"]
	r.pool = GameData.load_json("res://assets/data/upgrades_mage.json")
	r.base_stats = classes["mage"]["stats"]
	r.levels = {"arcane_bolt": 1}
	r.enemies = Enemies.new({}, {"max_enemies": 4, "separation": {"push": 0.0}}, {}, 1)
	r._recompute_stats()
	r.sheets["ward-burn"] = SpriteSheet.load_dir("res://assets/sprites/custom/ward-burn", "ward-burn")
	var sp: Dictionary = {}
	for u: Dictionary in r.pool["upgrades"]:
		if String(u.get("id", "")) == "sp_star_pants":
			sp = u["special"]
	r.trigger_special(sp)
	_check(r._fx.is_empty(), "Hoả y still draws %d effect(s) round the hero" % r._fx.size())
	r.free()


## User 2026-12-05: "Hoả y cần hiện vòng đỏ mờ mờ thể hiện phạm vi của chiêu": a faint red circle of its burn radius
## round the hero, drawn every frame (not an fx, so the 2026-11-25 rule above still holds), from data (range_ring).
func test_hoa_y_shows_a_faint_range_ring() -> void:
	var sp: Dictionary = {}
	for u: Dictionary in GameData.load_json("res://assets/data/upgrades_mage.json")["upgrades"]:
		if String(u.get("id", "")) == "sp_star_pants":
			sp = u["special"]
	_check(bool(sp.get("range_ring", false)), "Hoả y has no range_ring in its data")
	var rings: Array = Run.range_rings([sp, {"kind": "pulse", "radius": 50.0}])
	_check(rings.size() == 1 and is_equal_approx(float(rings[0]), float(sp.get("radius", 0.0))),
		"range_rings must give Hoả y's radius only, got %s" % [rings])


## User 2026-12-05: "vòng đỏ tôi thấy chưa được nằm ở giữa": the ring sat on the hero's feet (player_pos); the burn
## itself is centred on the body (player_pos + _hit_center), so is the ring.
func test_range_ring_is_centred_on_the_body() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/run.gd")
	_check("draw_arc(player_pos + _hit_center, r," in src, "the Hoả y ring must be drawn at the burn's centre")
