class_name RunThrows
extends RefCounted
## The run's thrown and strung skills, out of run.gd (plan B1, 2026-12-03): Dây thép (wires between stakes),
## Bom nổ (lobbed bombs) and Phát tên xuyên trời (the drawn arrow and its ground fire). Run keeps the lists
## (_wires, _lobs, _beams) and calls step_* every tick and draw_* when it draws.
##
## Example (in Run):
##   _throws().step_wires(dt); _throws().draw_beams()

var run: Node


func _init(p_run: Node) -> void:
	run = p_run


## Dây thép: each wire cuts a monster touching it (once per rehit s per monster), run.on_hit statuses with it; it snaps
## after its cuts or its life.
func step_wires(dt: float) -> void:
	var i := 0
	while i < run._wires.size():
		var w: Dictionary = run._wires[i]
		w["t"] = float(w["t"]) + dt
		w["life"] = float(w["life"]) - dt
		var a: Vector2 = w["a"]
		var b: Vector2 = w["b"]
		var cd: Dictionary = w["cd"]
		for key: Variant in cd.keys():
			cd[key] = float(cd[key]) - dt
			if float(cd[key]) <= 0.0:
				cd.erase(key)
		if float(w["t"]) >= WIRE_SET_TIME:   # armed once the stakes are in
			for e in run.enemies.living_within((a + b) * 0.5, a.distance_to(b) * 0.5 + 24.0):
				var p: Vector2 = run.enemies.center_of(e)
				var on := Geometry2D.get_closest_point_to_segment(p, a, b)
				if p.distance_to(on) > WIRE_REACH or cd.has(run.enemies.uid[e]) or int(w["cuts"]) <= 0:
					continue
				cd[run.enemies.uid[e]] = float(w["rehit"])
				w["cuts"] = int(w["cuts"]) - 1
				run.enemies.hit_circle(p, 2.0, float(w["dmg"]), float(w["kb"]), String(w["sid"]), run.on_hit(String(w["sid"])))
		if float(w["life"]) <= 0.0 or int(w["cuts"]) <= 0:
			run._wires.remove_at(i)
		else:
			i += 1


const WIRE_SET_TIME := 0.25   # the stakes' "set" animation
const WIRE_REACH := 12.0      # how close to the wire a monster's centre must come to be cut


## Wires: two stakes and a taut steel line between their coils, glinting; the line shivers in its last second.
func step_lobs(dt: float) -> void:
	var k := 0
	while k < run._lobs.size():
		var l: Dictionary = run._lobs[k]
		l["t"] = float(l["t"]) + dt
		if float(l["t"]) >= float(l["flight"]) + float(l["fuse"]):
			run._add_fx(String(l["sprite"]), String(l["anim"]), float(l["sc"]), float(l["dmg"]), -1.0, l["to"], String(l["sid"]), float(l["kb"]))
			run._lobs.remove_at(k)
			continue
		k += 1


## The bomb in its arc (a shadow under it on the ground), then fizzing where it landed, with one small bounce.
func draw_lobs() -> void:
	for l: Dictionary in run._lobs:
		var sh: SpriteSheet = run.sheets.get(String(l["sprite"]))
		if sh == null:
			continue
		var sc := float(l["sc"]) * float(sh.meta.get("px_scale", 1.0))
		var t := float(l["t"])
		var fl := float(l["flight"])
		var to: Vector2 = l["to"]
		if t < fl:
			var q := t / fl
			var ground: Vector2 = (l["from"] as Vector2).lerp(to, q)
			run.draw_set_transform(ground + Vector2(0, 6), 0.0, Vector2(1.0, 0.45))
			run.draw_circle(Vector2.ZERO, 5.0 + 3.0 * q, Color(0, 0, 0, 0.3))
			run.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if sh.has_animation("fly"):
				sh.draw(run, "fly", t, ground - Vector2(0, sin(PI * q) * float(l["height"])), sc)
		elif sh.has_animation("fuse"):
			var b := t - fl
			var hop := sin(PI * clampf(b / 0.15, 0.0, 1.0)) * 6.0   # a small bounce on landing
			sh.draw(run, "fuse", b, to - Vector2(0, hop), sc)


func step_beams(dt: float) -> void:
	var k := 0
	while k < run._beams.size():
		var b: Dictionary = run._beams[k]
		b["t"] = float(b["t"]) + dt
		if float(b["t"]) < 0.0:   # still drawing: the shot leaves from wherever the hero is when it looses
			b["at"] = run.player_pos + run._hit_center
			k += 1
			continue
		if not bool(b["fired"]):
			b["fired"] = true
			b["at"] = run.player_pos + run._hit_center
			b["once"] = {}
			b["done_len"] = 0.0
			Sfx.skill(String(b["sid"]))
		# user 2026-12-03 ("giống chưởng, không giống tên"): a real arrow flying fast along the line, hitting each
		# monster once as it passes (discs from where it was to where it is now)
		var a: Vector2 = b["at"]
		var d: Vector2 = b["dir"]
		var reach := minf(float(b["len"]), float(b["t"]) * float(b.get("speed", 1500.0)))
		var step := maxf(6.0, float(b["w"]))
		var s := float(b["done_len"])
		var trail: Dictionary = run.pool.get("skills", {}).get(String(b["sid"]), {}).get("fire_trail", {})
		while s <= reach:
			run.enemies.hit_circle_once(a + d * s, float(b["w"]), float(b["dmg"]), float(b["kb"]), String(b["sid"]), run.on_hit(String(b["sid"])), b["once"])
			if not trail.is_empty():   # user 2026-12-03: a blazing line of fire on the ground where it flew
				var tl := float(trail.get("time", 2.0))
				run.zones.append({"kind": "burn", "pos": a + d * s, "r": float(trail.get("radius", 20.0)), "wait": 0.0, "t": tl, "life": tl,
					"tick": 0.0, "src": String(b["sid"]), "dmg": float(b["dmg"]) * float(trail.get("damage_mul", 0.1)),
					"zd": {"tick": 0.5, "burn": {"time": 1.0, "dps_mul": 1.0}, "flames": true, "grow": 0.2}, "seed": s * 0.37 + float(b["t"])})
			s += step
		b["done_len"] = s
		if reach >= float(b["len"]) and float(b["t"]) >= float(b["len"]) / float(b.get("speed", 1500.0)) + 0.45:
			run._beams.remove_at(k)
			continue
		k += 1


func draw_beams() -> void:
	for b: Dictionary in run._beams:
		var sh: SpriteSheet = run.sheets.get(String(b["sprite"]))
		if sh == null:
			continue
		var sc := float(b["sc"]) * float(sh.meta.get("px_scale", 1.0))
		var a: Vector2 = b.get("at", run.player_pos + run._hit_center)
		var d: Vector2 = b["dir"]
		if float(b["t"]) < 0.0:   # the draw: the arrow nocked, turned to the target
			run.draw_set_transform(a, d.angle(), Vector2.ONE)
			sh.draw(run, "charge", sh.duration("charge") + float(b["t"]), Vector2.ZERO, sc)
			run.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		var reach := minf(float(b["len"]), float(b["t"]) * float(b.get("speed", 1500.0)))
		var fade := 1.0 if reach < float(b["len"]) else clampf(1.0 - (float(b["t"]) - float(b["len"]) / float(b.get("speed", 1500.0))) / 0.45, 0.0, 1.0)
		if reach < float(b["len"]):
			run.draw_set_transform(a + d * reach, d.angle(), Vector2.ONE)
			sh.draw(run, "arrow", float(b["t"]), Vector2.ZERO, sc)
			run.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_wires() -> void:
	var post: SpriteSheet = run.sheets.get(String(run.pool.get("skills", {}).get(String(run._wires[0]["sid"]) if not run._wires.is_empty() else "", {}).get("post_sprite", "wire-post")))
	for w: Dictionary in run._wires:
		var a: Vector2 = w["a"]
		var b: Vector2 = w["b"]
		var sc := 2.0 * (float(post.meta.get("px_scale", 1.0)) if post != null else 1.0)
		var lift := Vector2(0, -16.0)   # the coil at the top of a stake
		var t := float(w["t"])
		if t >= WIRE_SET_TIME:
			var wob := Vector2(0, sin(t * 60.0) * 1.5) if float(w["life"]) < 1.0 else Vector2.ZERO
			run.draw_line(a + lift, b + lift + wob, Color("4a5468"), 3.0)
			run.draw_line(a + lift, b + lift + wob, Color("e8eef8"), 1.0)
			var g := fposmod(t * 0.8, 1.0)   # a glint running along it
			run.draw_circle((a + lift).lerp(b + lift, g), 2.0, Color.WHITE)
		if post != null:
			var anim := "set" if t < WIRE_SET_TIME else "idle"
			post.draw(run, anim, t, a, sc)
			post.draw(run, anim, t, b, sc)
