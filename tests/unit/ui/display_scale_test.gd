extends RefCounted
## Display scale (Prefs.fit_scale): whole-number scales while the window holds the
## 1280x720 design, and a shrink below 1 when it does not (user 2026-11-17: a
## 1280x692 window piled the lobby's class card onto its buttons, because the
## layout always got a 720-high screen at scale 1 and ran off the bottom).

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_whole_number_scale_when_the_design_fits() -> void:
	_check(is_equal_approx(Prefs.fit_scale(Vector2(1280, 720), 0), 1.0), "1280x720: x1")
	_check(is_equal_approx(Prefs.fit_scale(Vector2(1366, 768), 0), 1.0), "1366x768: x1")
	_check(is_equal_approx(Prefs.fit_scale(Vector2(2560, 1440), 0), 2.0), "2560x1440: x2")
	_check(is_equal_approx(Prefs.fit_scale(Vector2(3840, 2160), 2), 2.0), "a chosen x2 that fits stays x2")


func test_a_smaller_window_shrinks_so_the_design_size_still_fits() -> void:
	var k := Prefs.fit_scale(Vector2(1280, 692), 0)
	_check(k < 1.0, "1280x692 shrinks, got %.3f" % k)
	_check(692.0 / k >= 719.9 and 1280.0 / k >= 1279.9, "the screen keeps 1280x720 design units, got %.1f x %.1f" % [1280.0 / k, 692.0 / k])
	var c := Prefs.fit_scale(Vector2(1920, 1000), 3)
	_check(1000.0 / c >= 719.9, "a chosen x3 that does not fit falls back to what fits, got %.2f" % c)


## User 2026-11-26 (lobby on a 1366x768 laptop, window ~1278x690): a canvas scaled by 0.96 with nearest
## filtering dropped one pixel row/column in ~25, so heroes drew with uneven, broken lines. Below the design size
## the game renders the whole 1280x720 frame 1:1 and shrinks the finished picture (viewport mode) instead.
func test_a_smaller_window_shrinks_the_finished_frame_not_the_canvas() -> void:
	_check(Prefs.fit_mode(Vector2(1278, 690)) == Window.CONTENT_SCALE_MODE_VIEWPORT, "1278x690: viewport mode (whole frame shrunk)")
	_check(Prefs.fit_mode(Vector2(1280, 720)) == Window.CONTENT_SCALE_MODE_DISABLED, "1280x720: 1:1, no shrink")
	_check(Prefs.fit_mode(Vector2(2560, 1440)) == Window.CONTENT_SCALE_MODE_DISABLED, "2560x1440: whole-number canvas scale")


## A phone (user 2026-11-30, APK on a 2208x1014 screen): the whole-number rule drew the 1280x720 frame 1:1 in one
## corner and left the rest empty; on mobile the frame is scaled to fill the screen (letterboxed).
func test_a_phone_screen_scales_the_frame_to_fill() -> void:
	_check(Prefs.fit_mode(Vector2(2208, 1014), true) == Window.CONTENT_SCALE_MODE_VIEWPORT, "phone: viewport mode, frame fills the screen")
	_check(Prefs.fit_mode(Vector2(2560, 1440), false) == Window.CONTENT_SCALE_MODE_DISABLED, "desktop keeps whole-number scale")


## A phone widens the frame: menu screens (laid out on 1280) move to the middle, the run fills it all.
func test_menus_centre_on_a_wide_phone_frame() -> void:
	_check(is_equal_approx(Prefs.menu_offset(1560.0, false, true), 140.0), "menu moves by half the extra width")
	_check(Prefs.menu_offset(1560.0, true, true) == 0.0, "the run fills the width itself")
	_check(Prefs.menu_offset(1920.0, false, false) == 0.0, "desktop never moves")


## Guard (2026-12-01, the loading screen on a phone): a menu screen moved to the middle of a wide phone frame must
## draw its full-width background from -menu_off, or a strip on the left stays empty.
func test_menu_backgrounds_fill_the_left_on_phones() -> void:
	var bad := []
	for dir in ["res://src/front", "res://src/lobby"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(dir + "/" + f)
			if src.contains("size.x") and RegEx.create_from_string("draw_rect\\(Rect2\\(0(\\.0)?, [^)]*size\\.x").search(src) != null:
				bad.append(f)
	_check(bad.is_empty(), "full-width background drawn from x=0 (use -Prefs.current().menu_off): %s" % [bad])


## Mobile audit 2026-12-05 #1: the Android status bar showed because the "fullscreen" setting (off by default)
## switched the phone to a window. A phone is always fullscreen; the desktop follows the setting.
func test_phone_is_always_fullscreen() -> void:
	_check(Prefs.window_mode(false, true) == DisplayServer.WINDOW_MODE_FULLSCREEN, "phone fullscreen even with the setting off")
	_check(Prefs.window_mode(false, false) == DisplayServer.WINDOW_MODE_WINDOWED, "desktop windowed with the setting off")
	_check(Prefs.window_mode(true, false) == DisplayServer.WINDOW_MODE_FULLSCREEN, "desktop fullscreen with the setting on")
