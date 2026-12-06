class_name Ambience
extends RefCounted
## Không khí vùng (design/regions.md, 2026-12-06): a region's animated ground decor and its airborne motes,
## from stages.json region "ambient". Neither blocks nor hurts anything.
##   decor: [{sprite, count}] scattered over the arena from a seed (same map every time), off solid props,
##          each with its own animation phase so a field of flowers does not sway in step.
##   air:   {sprite, per_cell, cell, drift [x, y] px/s}: motes on an endless grid of cells round the camera; each
##          drifts with the wind and wraps inside its cell, so only what is in view is computed.
##
## Example:
##   ambience = Ambience.new(stages.region(n).get("ambient", {}), arena_half, n * 7919, obstacles.solids)
##   for q in ambience.air_points(view, clock): sheet.draw(self, "play", clock + q.phase, q.p, scale)

const DECOR_GAP := 18.0   # px kept between a decor's anchor and a solid prop's foot circle

var decor: Array = []     # [{p: Vector2, sprite: String, phase: float}]
var air_sprite := ""
var _per_cell := 0
var _cell := 192.0
var _drift := Vector2.ZERO
var _seed := 0


func _init(def: Dictionary, arena_half: float, seed: int, solids: Array) -> void:
	_seed = seed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lim := arena_half - 24.0
	for kind: Dictionary in def.get("decor", []):
		var placed := 0
		var tries := 0
		var want := int(kind.get("count", 0))
		while placed < want and tries < want * 20:
			tries += 1
			var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim)).round()
			if _on_solid(p, solids):
				continue
			decor.append({"p": p, "sprite": String(kind.get("sprite", "")), "phase": rng.randf_range(0.0, 4.0)})
			placed += 1
	var air: Dictionary = def.get("air", {})
	air_sprite = String(air.get("sprite", ""))
	_per_cell = int(air.get("per_cell", 0))
	_cell = maxf(32.0, float(air.get("cell", 192.0)))
	var d: Array = air.get("drift", [0.0, 0.0])
	_drift = Vector2(float(d[0]), float(d[1]))


static func _on_solid(p: Vector2, solids: Array) -> bool:
	for s: Dictionary in solids:
		if p.distance_to(s["p"]) < float(s["r"]) + DECOR_GAP:
			return true
	return false


## Motes in [param view] at time [param t]: [{p, phase, id}]. A mote's place is a hash of its cell, plus the wind
## times t wrapped inside the cell, so it moves smoothly and the pattern never ends at the arena's or view's edge.
func air_points(view: Rect2, t: float) -> Array:
	var out: Array = []
	if air_sprite == "" or _per_cell <= 0:
		return out
	var c0 := Vector2i((view.position / _cell).floor()) - Vector2i.ONE
	var c1 := Vector2i((view.end / _cell).floor()) + Vector2i.ONE
	var shift := _drift * t
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for k in _per_cell:
				var h := hash([_seed, cx, cy, k])
				var local := Vector2(float(h & 0xffff) / 65535.0, float((h >> 16) & 0x7fff) / 32767.0) * _cell
				var off := Vector2(fposmod(local.x + shift.x, _cell), fposmod(local.y + shift.y, _cell))
				var p := Vector2(cx, cy) * _cell + off
				if view.has_point(p):
					out.append({"p": p, "phase": float(h % 997) / 97.0, "id": h})
	return out
