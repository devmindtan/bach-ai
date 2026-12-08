extends RefCounted
## Phone audit 2026-12-08: the trader's prompt box sat above the cart, so the hero (drawn after it) covered it and
## the centre-top wave call ("Một thương nhân … ghé qua!") lay on top of it. The box now sits under the object's
## feet and is drawn in a pass after the hero.

var failures: Array[String] = []


func test_box_sits_under_the_object() -> void:
	var scr: GDScript = load("res://src/run/world/map_events.gd")
	var r: Rect2 = scr.prompt_rect(Vector2(100, 200), Vector2(180, 91))
	if r.position.y <= 200.0:
		failures.append("prompt box top %.0f is not under the object's feet (200)" % r.position.y)
	if absf(r.get_center().x - 100.0) > 1.0:
		failures.append("prompt box is not centred on the object")


func test_prompts_are_drawn_after_the_hero() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/run.gd")
	var hero := src.find("hero.draw(self, _anim")
	var box := src.find("map_events.draw_prompts()")
	if box < 0 or box < hero:
		failures.append("map_events.draw_prompts() is not called after the hero is drawn")
