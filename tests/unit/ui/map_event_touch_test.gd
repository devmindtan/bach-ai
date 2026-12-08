extends RefCounted
## Phone audit 2026-12-08: a trader or altar opened only on E / ui_accept, so a phone (no keys) could never open
## one. On a phone, walking onto the event opens it once; it opens again only after the hero left its radius.

var failures: Array[String] = []


func test_phone_opens_on_arrival_once() -> void:
	var scr: GDScript = load("res://src/run/world/map_events.gd")
	if not scr.should_open(true, false, true, true):
		failures.append("phone: arriving by an armed event does not open it")
	if scr.should_open(true, false, false, true):
		failures.append("phone: an event opens again before the hero left it")
	if scr.should_open(false, false, true, true):
		failures.append("phone: an event opens from afar")


func test_pc_still_needs_the_key() -> void:
	var scr: GDScript = load("res://src/run/world/map_events.gd")
	if scr.should_open(true, false, true, false):
		failures.append("PC: walking onto an event opens it without E")
	if not scr.should_open(true, true, true, false):
		failures.append("PC: E by an event does not open it")


func test_prompt_names_no_key_on_phone() -> void:
	var scr: GDScript = load("res://src/run/world/map_events.gd")
	if String(scr.prompt(true, false)).contains("Bấm E"):
		failures.append("phone prompt names the E key")


class FakeRun:
	extends RefCounted
	var stage_number := 5
	var clock := 0.0
	var player_pos := Vector2.ZERO
	var _hit_center := Vector2.ZERO
	var opened := 0
	func open_event(_e: Dictionary) -> void:
		opened += 1


## step() end to end on a phone: walking onto the cart opens it once; leaving and coming back opens it again.
func test_phone_step_walk_on_opens_once() -> void:
	var me := MapEvents.new()
	var run := FakeRun.new()
	me.run = run
	me.cfg = {"radius": 46.0, "first_after": 999.0, "kinds": {"cart": {"wares": [{}]}}}
	me._next = 999.0
	me.touch = true
	me.active.append({"kind": "cart", "pos": Vector2(200, 0), "offer": {}, "life": 30.0, "hold": 0.0, "used": false})
	me.step(0.1)
	if run.opened != 0:
		failures.append("opened from afar")
	run.player_pos = Vector2(190, 0)
	me.step(0.1)
	me.step(0.1)
	if run.opened != 1:
		failures.append("walking on opened it %d times, want 1" % run.opened)
	run.player_pos = Vector2.ZERO
	me.step(0.1)
	run.player_pos = Vector2(190, 0)
	me.step(0.1)
	if run.opened != 2:
		failures.append("coming back did not open it again (%d)" % run.opened)
