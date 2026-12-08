extends RefCounted
## Phone audit 2026-12-08: the wave call ("Một thương nhân lang thang ghé qua!") and the edge pointers measured the
## HUD view as viewport / current_scale, ignoring the phone's hud_scale: on a 1560 phone the call started at 575 and
## ran off the right edge. The HUD view is viewport / current_scale / hud_scale.

var failures: Array[String] = []


func test_phone_view_centre_is_screen_centre() -> void:
	var v: Vector2 = RunHud.hud_view(Vector2(1560, 720), 1.0, 1.4)
	if absf(v.x * 0.5 * 1.4 - 780.0) > 0.5:
		failures.append("phone HUD centre maps to %s, want 780" % (v.x * 0.5 * 1.4))


func test_pc_view_unchanged() -> void:
	var v: Vector2 = RunHud.hud_view(Vector2(1280, 720), 1.0, 1.0)
	if v != Vector2(1280, 720):
		failures.append("PC HUD view %s" % v)
