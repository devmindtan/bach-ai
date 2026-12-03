extends RefCounted
## Vua Nhầy Cuồng Nộ, Vua Thạch Nhầy's phase 2 (design/bosses.md): Mưa nhầy drops slime from the sky (one on the
## hero, the first ones leave slimes) and it leaps at once when the hero runs far.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _enemies(hero: Vector2) -> Enemies:
	var boss := {"sprite": "b", "behaviour": "boss_slime", "boss": true, "hp": 1000.0, "damage": 10.0, "speed": 20.0,
		"xp": 1.0, "jump_every": 5.0, "windup": 0.3, "jump_time": 0.4, "slam_damage": 20.0, "slam_reach": 2.0,
		"rage_at": 0.5, "rage_jump_every": 9.0, "rage_windup": 0.3,
		"phase2": {"name": "Vua Nhầy Cuồng Nộ", "transition": 0.1, "push": 0.0},
		"slime_rain": {"every": 6.0, "count": 5, "spread": 100.0, "delay": 1.0, "radius": 26.0, "damage": 16.0,
			"spawn": 2, "into": "s"}, "leap_far": 300.0}
	var slime := {"sprite": "b", "behaviour": "chase", "hp": 10.0, "damage": 5.0, "speed": 10.0, "xp": 1.0}
	var sheet := SpriteSheet.from_meta("b", {"frames": 1, "frame_size": [48, 48], "fps": 8.0, "anchor": [24.0, 47.0],
		"body": {"anim": "default", "center": [24.0, 32.0], "radius": 16.0}})
	var e := Enemies.new({"b": boss, "s": slime}, {"max_enemies": 20, "separation": {"push": 0.0}}, {"b": sheet}, 1)
	e.spawn("b", Vector2(200, 0))
	e.hp[0] = 499.0
	e.charge_cd[0] = 9.0
	for k in 5:   # past the 0.1 s transition
		e.step(1.0 / 30.0, hero, hero)
	return e


func test_rain_marks_drops_one_on_the_hero_and_two_leave_slimes() -> void:
	var e := _enemies(Vector2(100, 0))
	_check(e.blast_pos.size() == 5, "5 drops marked, got %d" % e.blast_pos.size())
	_check(e.blast_pos.size() > 0 and e.blast_pos[0].distance_to(Vector2(100, 0)) < 1.0, "the first drop falls on the hero")
	var before := e.count
	for k in 40:   # the 1 s fall
		e.step(1.0 / 30.0, Vector2(100, 0), Vector2(100, 0))
	_check(e.blast_pos.is_empty(), "every drop has landed, %d left" % e.blast_pos.size())
	_check(e.count - before == 2, "two drops leave a slime, got %d" % (e.count - before))


func test_no_rain_before_phase_two() -> void:
	var e := _enemies(Vector2(100, 0))
	e.spawn("b", Vector2(-200, 0))   # a second boss, still in phase 1
	e.step(1.0 / 30.0, Vector2(100, 0), Vector2(100, 0))
	_check(e.phase_on[e.count - 1] == 0 and e.blast_pos.size() == 5, "a phase 1 boss drops nothing")


func test_leaps_at_once_when_the_hero_runs_far() -> void:
	var e := _enemies(Vector2(100, 0))
	e.step(1.0 / 30.0, Vector2(900, 0), Vector2(900, 0))
	_check(e.state[0] == Enemies.WINDUP, "the boss crouches to leap (hero 700 px away, cooldown 9 s)")
