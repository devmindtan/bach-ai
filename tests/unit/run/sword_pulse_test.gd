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
	# user 2026-12-06: "để nó xoay nhiều thời gian hơn là tầm 3s gây ...% sát thương mỗi ...giây"
	_check(float(sp.get("spin", 0.0)) >= 2.5, "Thánh kiếm spins ~3 s, got %s" % sp.get("spin"))
	_check(float(sp.get("beat", 0.0)) > 0.0 and float(sp.get("beat", 0.0)) <= 0.6, "a hit every <= 0.6 s, got %s" % sp.get("beat"))
	_check(float(sp.get("radius", 999.0)) <= 125.0, "Thánh kiếm radius a bit smaller than 150, got %s" % sp.get("radius"))


func test_beats_spread_over_the_spin() -> void:
	_check(SpecialPulse.beat_times_every(0.5, 3.0).size() == 6, "every 0.5 s over 3 s = 6 beats")
	var t: Array[float] = SpecialPulse.beat_times(5, 1.0)
	_check(t.size() == 5 and is_zero_approx(t[0]) and t[4] <= 1.0 and t[4] >= 0.75, "5 beats from 0 to ~0.8 s, got %s" % [t])
	_check(SpecialPulse.beat_times(1, 1.0) == ([0.0] as Array[float]), "one beat = the old single hit")


func test_the_ring_keeps_spinning_then_fades() -> void:
	# anim 14 frames at 14 fps; frames 2..10 (0.143..0.786 s) are the full spin, looped until the fade
	var a := 2.0 / 14.0
	var b := 11.0 / 14.0
	_check(is_equal_approx(SpecialPulse.sustain_t(0.05, 3.0, 1.0, a, b), 0.05), "grow-in plays as is")
	var mid := SpecialPulse.sustain_t(1.7, 3.0, 1.0, a, b)
	_check(mid >= a and mid < b, "mid-spin stays in the spin frames, got %.3f" % mid)
	_check(SpecialPulse.sustain_t(2.95, 3.0, 1.0, a, b) > b, "the end fades out, got %.3f" % SpecialPulse.sustain_t(2.95, 3.0, 1.0, a, b))
