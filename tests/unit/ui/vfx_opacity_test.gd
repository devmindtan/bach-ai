extends RefCounted
## A2 (production/plans/2026-12-03-player-feedback.md): Độ đậm hiệu ứng, 10..100 % in steps of 10, scales the
## skill effects' alpha on top of the Hiệu ứng level.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_steps_of_ten_wrap_at_both_ends() -> void:
	_check(Prefs.next_opacity(50, 1) == 60, "50 + 1 step = 60")
	_check(Prefs.next_opacity(100, 1) == 10, "past 100 wraps to 10")
	_check(Prefs.next_opacity(10, -1) == 100, "below 10 wraps to 100")


func test_opacity_scales_the_level_alpha() -> void:
	var p := Prefs.new()
	p.vfx = 0
	p.vfx_opacity = 40
	_check(is_equal_approx(p.vfx_alpha(), float(Prefs.VFX_ALPHA[0]) * 0.4), "40 %% of the full level's alpha, got %.2f" % p.vfx_alpha())
	p.free()
