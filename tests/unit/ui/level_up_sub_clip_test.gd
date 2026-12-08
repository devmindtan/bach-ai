extends RefCounted
## Phone audit 2026-12-08 (04e-level-up-long-phone): a long "★ Bậc V · Thêm: (…)" sub-line could not shrink, so the
## strip's middle column grew past its clipping holder and both lines were cut mid-word with no "…". The last part
## of the sub-line now shrinks and ends in an ellipsis.

var failures: Array[String] = []


func test_long_milestone_part_shrinks() -> void:
	var l: Label = LevelUpMobile.shrink_label(" · ★ Bậc V · Thêm: (Làm chậm 1,5 s, quấn 0,8 s, xuyên 2 quái)", 30, Color.WHITE)
	if l.get_minimum_size().x > 60.0:
		failures.append("milestone part min width %s, want <= 60" % l.get_minimum_size().x)
	if l.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS:
		failures.append("milestone part has no ellipsis")
	l.free()
