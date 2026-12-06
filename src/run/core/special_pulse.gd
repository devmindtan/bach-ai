class_name SpecialPulse
extends RefCounted
## A "pulse" special (Thánh kiếm) that hits on several beats while its ring spins (user 2026-12-06), not once.
## "spin" s + "beat" s: the ring spins that long and hits damage_mul every beat (user: "xoay tầm 3s gây ...%
## mỗi ...giây"). Without them, "ticks" splits damage_mul over one play of the ring. Only the first beat knocks back.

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


## Beats every [param beat] s over [param spin] s, the first at 0.
static func beat_times_every(beat: float, spin: float) -> Array[float]:
	var out: Array[float] = []
	var t := 0.0
	while t < spin - 0.001:
		out.append(t)
		t += maxf(0.05, beat)
	return out


## Time into a one-shot ring anim of [param anim_len] s drawn for [param life] s: the grow-in [0, a) plays once,
## the spin [a, b) loops, the fade [b, anim_len) plays at the end.
static func sustain_t(t: float, life: float, anim_len: float, a: float, b: float) -> float:
	var tail := anim_len - b
	if t < a:
		return t
	if t >= life - tail:
		return minf(anim_len - 0.0001, b + t - (life - tail))
	return a + fmod(t - a, b - a)


## Starts a pulse of [param total] damage within [param reach] of the hero.
func start(sp: Dictionary, reach: float, total: float, src: String, spin: float) -> void:
	var times := beat_times_every(float(sp["beat"]), float(sp["spin"])) if sp.has("beat") and sp.has("spin") \
		else beat_times(int(sp.get("ticks", 1)), spin)
	var each := total if sp.has("beat") else total / times.size()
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
		Sfx.play("sword_beat")
		run.enemies.hit_circle(run.player_pos + run._hit_center, float(b["reach"]), float(b["dmg"]), 0.0, String(b["src"]))
