extends RefCounted
## Không khí vùng (design/regions.md, 2026-12-06): ground decor is scattered from a seed (same map every time),
## never on a solid prop; airborne motes fill every cell of the view and drift without jumping.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _def() -> Dictionary:
	return {"decor": [{"sprite": "decor-a", "count": 30}, {"sprite": "decor-b", "count": 10}],
		"air": {"sprite": "air-a", "per_cell": 2, "cell": 200.0, "drift": [12.0, 20.0]}}


func test_decor_is_seeded_and_counted() -> void:
	var a := Ambience.new(_def(), 1400.0, 77, [])
	var b := Ambience.new(_def(), 1400.0, 77, [])
	_check(a.decor.size() == 40, "places every decor: %d" % a.decor.size())
	_check(str(a.decor) == str(b.decor), "same seed, same map")
	_check(str(Ambience.new(_def(), 1400.0, 78, []).decor) != str(a.decor), "another stage, another map")
	for d: Dictionary in a.decor:
		_check(absf(d["p"].x) <= 1400.0 and absf(d["p"].y) <= 1400.0, "decor inside the arena: %s" % d["p"])


func test_decor_keeps_off_solid_props() -> void:
	var solids: Array = []
	for i in 200:
		solids.append({"p": Vector2(-1300 + (i % 20) * 130, -1300 + (i / 20) * 130), "r": 14.0})
	var a := Ambience.new(_def(), 1400.0, 5, solids)
	for d: Dictionary in a.decor:
		for s: Dictionary in solids:
			_check(d["p"].distance_to(s["p"]) >= float(s["r"]) + Ambience.DECOR_GAP, "decor on a prop at %s" % d["p"])


func test_air_fills_each_cell_of_the_view() -> void:
	var a := Ambience.new(_def(), 1400.0, 5, [])
	var view := Rect2(Vector2(-640, -360), Vector2(1280, 720))
	var pts := a.air_points(view, 3.0)
	var cells := {}
	for q: Dictionary in pts:
		cells[Vector2i((q["p"] / 200.0).floor())] = true
	_check(pts.size() >= 2 * 6 * 3, "about per_cell motes in each view cell: %d" % pts.size())
	_check(cells.size() >= 6 * 3, "motes spread over the view: %d cells" % cells.size())


func test_air_drifts_without_jumping() -> void:
	var a := Ambience.new(_def(), 1400.0, 5, [])
	var view := Rect2(Vector2(-100, -100), Vector2(200, 200))
	var p0: Array = a.air_points(view, 10.0)
	var p1: Array = a.air_points(view, 10.05)
	var near := 0
	for q: Dictionary in p1:
		for o: Dictionary in p0:
			if int(o["id"]) == int(q["id"]) and o["p"].distance_to(q["p"]) < 3.0:
				near += 1
	_check(near >= p1.size() - 2, "a mote moves a little per frame, not a jump: %d of %d" % [near, p1.size()])
