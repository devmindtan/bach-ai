class_name GuardedChest
extends RefCounted
## P3 (production/plans/2026-12-03-player-feedback.md, players: "the middle of a run is dull"): Rương có quái canh.
## At run_config "guarded_chest".at s a locked chest appears dist px from the hero with count monsters of the
## stage's first wave (one of them its elite) standing round it; when every guard is dead the chest drops as a
## normal chest pickup. Not in challenges, shots with --spawn-only / --crowd, or benches.
##
## Example:
##   guarded = GuardedChest.new(self, cfg.get("guarded_chest", {})); guarded.step(); guarded.draw()

var run: Node
var cfg: Dictionary
var pos := Vector2.INF   # INF: not out yet
var guards := PackedInt32Array()
var done := false


func _init(p_run: Node, p_cfg: Dictionary) -> void:
	run = p_run
	cfg = p_cfg


func step() -> void:
	if cfg.is_empty() or done:
		return
	if pos == Vector2.INF:
		if run.clock >= float(cfg.get("at", 150.0)) and _allowed():
			_spawn()
		return
	for u in guards:
		if run.enemies.index_of_uid(u) >= 0:
			return
	done = true   # every guard is down: the chest is free
	run._drop_chest(pos)
	run.wave_call = String(cfg.get("open_call", "Rương đã mở!"))
	run.wave_call_t = 2.0


func _allowed() -> bool:
	return run.challenge_id == "" and run._spawn_only == "" and run._crowd == 0 and run.skill_dps <= 0.0 \
		and run.bench <= 0 and not (run.stage.get("waves", []) as Array).is_empty()


func _spawn() -> void:
	var id := String((run.stage["waves"][0] as Dictionary).get("monster", "")).get_slice("@", 0)
	if run.enemies.kind_of(id) < 0:
		done = true
		return
	var lim: float = run._arena_half - 80.0
	pos = (run.player_pos + Vector2.from_angle(run.rng.randf() * TAU) * float(cfg.get("dist", 260.0))).clamp(Vector2(-lim, -lim), Vector2(lim, lim))
	var n := int(cfg.get("count", 6))
	for k in n:
		var who := id + "@elite" if k == 0 and run.enemies.kind_of(id + "@elite") >= 0 else id
		if run.enemies.spawn(who, pos + Vector2.from_angle(TAU * k / float(n)) * float(cfg.get("ring", 44.0))):
			guards.append(run.enemies.uid[run.enemies.count - 1])
	run.wave_call = String(cfg.get("call", "Một rương báu có quái canh!"))
	run.wave_call_t = 2.6


## The locked chest with its chain ring while guarded.
func draw() -> void:
	if pos == Vector2.INF or done:
		return
	var sh: SpriteSheet = run.sheets.get(run._chest_sprite)
	if sh != null:
		sh.draw(run, sh.animation_names()[0], 0.0, pos, run._sprite_scale * 1.4)
	var pulse := 0.6 + 0.4 * sin(run.clock * 4.0)
	run.draw_arc(pos, 30.0, 0.0, TAU, 32, Color(0.95, 0.75, 0.3, pulse), 2.0)
	for k in 8:   # a chain of links round it
		var a: float = TAU * k / 8.0 + run.clock * 0.6
		run.draw_rect(Rect2(pos + Vector2.from_angle(a) * 30.0 - Vector2(2, 2), Vector2(4, 4)), Color(0.35, 0.3, 0.28))
