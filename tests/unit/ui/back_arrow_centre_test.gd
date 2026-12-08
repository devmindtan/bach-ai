extends RefCounted
## User 2026-12-08 (Android settings): "nút mũi tên trở về cũng không nằm chính giữa". The ◂ was a font glyph, which
## sits off its cell; the arrow is now a triangle whose box is centred in the 96x80 button.

var failures: Array[String] = []


func test_back_arrow_is_centred() -> void:
	var size := Vector2(96, 80)
	var pts: PackedVector2Array = MobileKit.back_arrow_points(size)
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var mid := (lo + hi) / 2.0
	if mid.distance_to(size / 2.0) > 0.5:
		failures.append("arrow box centre %s, button centre %s" % [mid, size / 2.0])


func test_back_button_draws_no_glyph() -> void:
	var host := Control.new()
	var b := MobileKit.back_button(host, Vector2.ZERO, func() -> void: pass)
	for c in b.get_children():
		if c is Label:
			failures.append("the back arrow is still a font glyph")
	host.free()
