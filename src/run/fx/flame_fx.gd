class_name FlameFx
extends RefCounted
## Living fire drawn as particles (user 2026-12-03: "lửa làm gì có hình dạng cố định", then "dùng hiệu ứng cháy này
## sửa lại hiệu ứng cháy hiện tại"): soft tongues rise from a glowing bed, drift and sway, shrink, and go from
## yellow at the base to orange and red as they climb and fade. Each patch has its own seed, so no two flicker alike.
## Used by Phát tên xuyên trời's ground fire, Tường lửa and the Bỏng status on monsters.

const COLS := [Color("ffe080"), Color("ffa830"), Color("f06a1a"), Color("c8301a"), Color("6a1008")]
## Other "fires" drawn the same way (plan C2, 2026-12-03): Trúng độc's toxic fumes.
const PALETTES := {"fire": COLS,
	"poison": [Color("e0ffb0"), Color("a8f060"), Color("5ac83a"), Color("2a8a2a"), Color("164a16")]}


## One patch of fire whose bed is at [param c], [param r] wide, [param n] tongues; [param k] (0..1) scales it for
## swelling in / dying down; [param alpha] for see-through use (statuses); [param bed] draws the glowing bed.
static func patch(canvas: CanvasItem, c: Vector2, r: float, seed: float, clock: float, k := 1.0, n := 12,
		alpha := 1.0, bed := true, palette := "fire") -> void:
	var cols: Array = PALETTES.get(palette, COLS)
	if k <= 0.0:
		return
	if bed:
		canvas.draw_circle(c + Vector2(0, 2), r * 0.7 * k, Color(0.48, 0.08, 0.06, 0.35 * k * alpha))
	for i in n:
		var rate := 1.3 + fmod(absf(seed) * 3.1 + i * 0.77, 0.9)
		var ph := fposmod(clock * rate + i / float(n) + seed, 1.0)   # 0 = just born at the bed, 1 = burnt out on top
		var sx := sin(seed * 5.0 + i * 2.3) * r * 0.6
		var drift := sin(clock * 3.0 + i * 1.9 + seed) * r * 0.25 * ph
		var p := c + Vector2(sx + drift, -ph * r * 1.6 * k)
		var size := r * 0.3 * (1.0 - ph * 0.8) * k
		var idx := ph * float(cols.size() - 1)
		var col: Color = (cols[int(idx)] as Color).lerp(cols[mini(int(idx) + 1, cols.size() - 1)], idx - floorf(idx))
		col.a = (1.0 - ph * ph) * 0.9 * k * alpha
		canvas.draw_set_transform(p, sin(clock * 4.0 + i) * 0.25, Vector2(0.65, 1.5))   # a tongue, taller than wide
		canvas.draw_circle(Vector2.ZERO, size, col)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A line of fire from [param a] to [param b]: overlapping patches every [param step] px.
static func line(canvas: CanvasItem, a: Vector2, b: Vector2, r: float, seed: float, clock: float, k := 1.0,
		step := 10.0) -> void:
	var length := a.distance_to(b)
	var m := maxi(1, int(length / step))
	for j in m + 1:
		var p := a.lerp(b, float(j) / m)
		patch(canvas, p, r, seed + j * 0.37, clock, k, 8)
