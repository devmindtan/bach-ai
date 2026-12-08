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
