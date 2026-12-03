extends RefCounted
## Yêu Tinh Khiên (user 2026-12-03, "quái khiên trước"): a monster with front_guard takes only its mul of a hit
## pushing it away from the hero (a hit from the front); a hit from behind and a hit with no push land in full.

var failures: Array[String] = []


func _field() -> Enemies:
	var monsters := {"guard": {"sprite": "blob", "behaviour": "chase", "hp": 1000.0, "damage": 1.0, "speed": 0.0, "xp": 1.0,
		"scale": 2, "front_guard": {"mul": 0.25, "half_angle_deg": 70.0}}}
	var blob := SpriteSheet.from_meta("blob", {"frames": 1, "frame_size": [24, 24], "fps": 8.0, "anchor": [12.0, 12.0],
		"body": {"anim": "default", "center": [12.0, 12.0], "radius": 6.0}})
	var e := Enemies.new(monsters, {"max_enemies": 4, "separation": {"push": 0.0}}, {"blob": blob}, 1)
	e.spawn("guard", Vector2(100, 0))
	e.hero_at = Vector2.ZERO   # the hero on its left: its front faces left
	return e


func test_a_hit_from_the_front_is_mostly_blocked() -> void:
	var e := _field()
	var hp0: float = e.hp[0]
	e._damage(0, 100.0, Vector2(200, 0), "blade_arc")   # pushed away from the hero: hit from the front
	if not is_equal_approx(hp0 - e.hp[0], 25.0):
		failures.append("a front hit should deal 25 of 100, dealt %s" % (hp0 - e.hp[0]))


func test_a_hit_from_behind_or_without_push_lands_in_full() -> void:
	var e := _field()
	var hp0: float = e.hp[0]
	e._damage(0, 100.0, Vector2(-200, 0), "blade_arc")   # pushed toward the hero: hit from behind
	if not is_equal_approx(hp0 - e.hp[0], 100.0):
		failures.append("a hit from behind should land in full, dealt %s" % (hp0 - e.hp[0]))
	var hp1: float = e.hp[0]
	e._damage(0, 50.0, Vector2.ZERO, "burn")
	if not is_equal_approx(hp1 - e.hp[0], 50.0):
		failures.append("a hit with no push (a burn tick) should land in full, dealt %s" % (hp1 - e.hp[0]))
