class_name KeystoneMods
extends RefCounted
## Keystone mechanics of the epic / legendary card trees (plan E1, design/keystones-e1.md, user 2026-12-06 "làm hết
## danh sách"). A keystone node's "mods" (card_trees.json) may hold:
##   echo {delay, mul}        the cast repeats once after delay s at mul damage (Dư chấn, Ảnh sát…)
##   pull {radius, px}        on cast, monsters within radius of the hero are yanked px toward it (Mắt bão…)
##   execute float            this skill's hits kill a normal monster under that share of its hp (Tử hình…)
##   death_burst {mul, size}  a monster this skill kills bursts with the skill's look, mul damage (Vỡ băng…)
##   around_hero true         crowd / random / nearest casts land on a ring round the hero (Vòng lửa…)
##   heal_cast float          each cast heals that share of max hp (Thánh địa)

const BURSTS_PER_STEP := 6   # death bursts chain (a burst kill bursts too): at most this many a step

var run: Node
var _echoes: Array = []      # {t, sid, ts, how, mul}
var _bursts_left := BURSTS_PER_STEP


func _init(p_run: Node) -> void:
	run = p_run


## Called after every hero cast of [param sid].
func on_cast(sid: String, ts: Dictionary, how: String) -> void:
	var m: Dictionary = run.tree_mods(sid)
	if m.is_empty():
		return
	if m.has("echo") and is_equal_approx(float(run._echo_mul), 1.0):   # an echo does not echo again
		var e: Dictionary = m["echo"]
		_echoes.append({"t": float(e.get("delay", 0.5)), "sid": sid, "ts": ts, "how": how, "mul": float(e.get("mul", 0.5))})
	if m.has("pull"):
		var p: Dictionary = m["pull"]
		var c: Vector2 = run.player_pos + run._hit_center
		for i in run.enemies.living_within(c, float(p.get("radius", 160.0))):
			run.enemies.pos[i] = pull_to(run.enemies.pos[i], c, float(p.get("px", 40.0)), 20.0)
	if m.has("execute"):
		run.enemies.execute_by[sid] = float(m["execute"])
	if m.has("heal_cast"):
		var before: float = run.hp
		run.hp = minf(float(run.stats["max_hp"]), run.hp + float(run.stats["max_hp"]) * float(m["heal_cast"]))
		run.healed += run.hp - before
		run._add_to(run.heal_by, sid, run.hp - before)
		if run.hp > before:
			Sfx.play("heal")


## Runs the echoes due this step.
func step(dt: float) -> void:
	_bursts_left = BURSTS_PER_STEP
	var due: Array = []
	for e: Dictionary in _echoes:
		e["t"] = float(e["t"]) - dt
		if float(e["t"]) <= 0.0:
			due.append(e)
	for e: Dictionary in due:
		_echoes.erase(e)
		run._echo_mul = float(e["mul"])
		run._casts().cast(String(e["sid"]), e["ts"], String(e["how"]))
		run._echo_mul = 1.0


## A monster killed by [param src] at [param at]: its death burst, if the skill's keystone has one.
func on_kill(src: String, at: Vector2) -> void:
	var m: Dictionary = run.tree_mods(src)
	if not m.has("death_burst") or _bursts_left <= 0:
		return
	_bursts_left -= 1
	Sfx.skill(src)
	var b: Dictionary = m["death_burst"]
	var ts: Dictionary = run.pool.get("skills", {}).get(src, {})
	var sc: float = run._sprite_scale * run.skill_size(src) * float(b.get("size", 0.6))
	run._add_fx(run._skill_sprite(src, ts), String(ts.get("anim", "burst")), sc, run.skill_damage(src) * float(b.get("mul", 0.5)),
		-1.0, at, src, 60.0)


## [param p] moved [param px] toward [param c], stopping [param keep] short of it.
static func pull_to(p: Vector2, c: Vector2, px: float, keep: float) -> Vector2:
	var d := p.distance_to(c)
	if d <= keep:
		return p
	return p + (c - p) / d * minf(px, d - keep)


## [param n] spots evenly on a ring of [param r] round [param c], turned by [param turn] (around_hero).
static func ring(c: Vector2, n: int, r: float, turn: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k in maxi(1, n):
		out.append(c + Vector2.from_angle(turn + k * TAU / maxi(1, n)) * r)
	return out
