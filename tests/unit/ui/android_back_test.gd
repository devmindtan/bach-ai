extends RefCounted
## Phone audit 2026-12-08: Godot quits on the Android back gesture by default (application/config/quit_on_go_back
## = true), so a back swipe anywhere, mid-run too, closed the game. Back now acts as one Esc press (ui_cancel, and pause in a run).

var failures: Array[String] = []


func test_back_does_not_quit() -> void:
	if bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)):
		failures.append("application/config/quit_on_go_back is still true: Android back closes the game")


func test_back_is_an_esc_press() -> void:
	var evs: Array = Prefs.back_events()
	if evs.size() != 2 or not (evs[0] is InputEventKey) or (evs[0] as InputEventKey).keycode != KEY_ESCAPE \
			or not (evs[0] as InputEventKey).pressed or (evs[1] as InputEventKey).pressed:
		failures.append("Android back is not one Esc press + release: %s" % [evs])
