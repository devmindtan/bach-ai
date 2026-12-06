class_name SpecialPulse
extends RefCounted
## A "pulse" special (Thánh kiếm) that hits on several beats while its ring spins (user 2026-12-06), not once.
## The special's "ticks" splits damage_mul over the beats; only the first beat knocks back.

var run: Node
var _beats: Array = []      # {t, reach, dmg, src}


func _init(p_run: Node) -> void:
	run = p_run


## When the beats of [param ticks] hits land over a spin of [param spin] s: the first at 0, the rest evenly after.
static func beat_times(ticks: int, spin: float) -> Array[float]:
	var out: Array[float] = []
	var n := maxi(1, ticks)
	for k in n:
		out.append(spin * k / n)
	return out


## Starts a pulse of [param total] damage within [param reach] of the hero.
func start(sp: Dictionary, reach: float, total: float, src: String, spin: float) -> void:
	var times := beat_times(int(sp.get("ticks", 1)), spin)
	var each := total / times.size()
	run.enemies.hit_circle(run.player_pos + run._hit_center, reach, each, float(sp.get("knockback", 160.0)), src)
	for k in range(1, times.size()):
		_beats.append({"t": times[k], "reach": reach, "dmg": each, "src": src})


## Lands the beats due this step, round the hero where he is now (the ring follows him).
func step(dt: float) -> void:
	var due: Array = []
	for b: Dictionary in _beats:
		b["t"] = float(b["t"]) - dt
		if float(b["t"]) <= 0.0:
			due.append(b)
	for b: Dictionary in due:
		_beats.erase(b)
		run.enemies.hit_circle(run.player_pos + run._hit_center, float(b["reach"]), float(b["dmg"]), 0.0, String(b["src"]))
