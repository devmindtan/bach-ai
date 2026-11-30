extends RefCounted
## HUD text drawn with draw_string is out of the UI audit's reach, so its gaps are checked here from the font
## (user 2026-11-30: the hero's name sat on the hp bar and the level digit on "CẤP").

var failures: Array[String] = []


func test_name_clears_the_hp_bar() -> void:
	var f := ThemeDB.fallback_font
	var bottom := RunHud.name_baseline(f) + f.get_descent(RunHud.NAME_SZ)
	if bottom > RunHud.HP_TOP - 2.0 - 2.0:   # the bar's 2 px black frame, then 2 px air
		failures.append("name bottom %s, bar frame top %s" % [bottom, RunHud.HP_TOP - 2.0])


func test_level_digit_clears_cap_label() -> void:
	var f := ThemeDB.fallback_font
	var cy := RunHud.BADGE_C.y
	var digit_bottom := RunHud.level_baseline(f, cy)   # digits sit on the baseline
	var cap_top := RunHud.cap_baseline(f, cy) - f.get_ascent(RunHud.CAP_SZ)   # the accent of Ấ reaches the ascent
	if digit_bottom > cap_top - 1.0:
		failures.append("digit bottom %s, CẤP top %s" % [digit_bottom, cap_top])
