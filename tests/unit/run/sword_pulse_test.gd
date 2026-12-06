extends RefCounted
## User 2026-12-06 (Thánh kiếm): "nó còn quay thì còn gây sát thương chứ gây sát thương có 1 lần vậy, làm nhỏ lại
## 1 xíu": the sword ring hits on several beats while it spins, the beats spread over the spin, and it is smaller.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _aegis() -> Dictionary:
	for u: Dictionary in GameData.load_json("res://assets/data/upgrades_knight.json").get("upgrades", []):
		if String(u.get("id", "")) == "sp_aegis_blade":
			return u["special"]
	return {}


func test_the_ring_hits_while_it_spins() -> void:
	var sp := _aegis()
	_check(int(sp.get("ticks", 1)) >= 4, "Thánh kiếm hits on >= 4 beats, got %d" % int(sp.get("ticks", 1)))
	_check(float(sp.get("radius", 999.0)) <= 125.0, "Thánh kiếm radius a bit smaller than 150, got %s" % sp.get("radius"))


func test_beats_spread_over_the_spin() -> void:
	var t: Array[float] = SpecialPulse.beat_times(5, 1.0)
	_check(t.size() == 5 and is_zero_approx(t[0]) and t[4] <= 1.0 and t[4] >= 0.75, "5 beats from 0 to ~0.8 s, got %s" % [t])
	_check(SpecialPulse.beat_times(1, 1.0) == ([0.0] as Array[float]), "one beat = the old single hit")
